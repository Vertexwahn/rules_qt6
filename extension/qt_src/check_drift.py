#!/usr/bin/env python3
"""Reports what the overlays need for a Qt version, compared with the base version.

Usage: python3 extension/qt_src/check_drift.py <version> [--base <version>] [--cache <dir>] [component ...]

The overlays are written for the base version (by default the first version of `SOURCES` in
versions.bzl). For `<version>`, each component reports:

* missing: files the overlay names (with the deltas of <version>) that do not exist in <version>.
* new: sources that the CMake files of <version> build, but the overlay does not name, and that
  are not already unnamed in the base version (they need an `add` delta, unless a glob picks
  them up or the build does not need them).

Source archives are downloaded once into the cache directory. Exits with status 1 if any
component reports something.
"""

import argparse
import ast
import base64
import concurrent.futures
import hashlib
import os
import re
import sys
import tarfile
import urllib.request

_HERE = os.path.dirname(os.path.abspath(__file__))
_SOURCE_EXTENSIONS = (".c", ".cc", ".cpp", ".cxx", ".mm")
_NAMED_EXTENSIONS = _SOURCE_EXTENSIONS + (".h", ".hpp", ".qml", ".js", ".mjs", ".json", ".qrc", ".rep")
_SKIP_DIRS = ("/tests/", "/examples/", "/doc/", "/manual/", "/benchmarks/", "/coin/")

# Platforms that rules_qt does not build Qt for (Linux, macOS and Windows only)
_SKIP_PLATFORMS = ("android", "emscripten", "harmonyos", "haiku", "integrity", "ios", "ohos", "qnx", "vxworks", "wasm")


def _sources(version):
    """Component -> (urls, strip_prefix, sha256 hex) from sources/<version>.bzl."""
    with open(os.path.join(_HERE, "sources", version + ".bzl")) as f:
        text = f.read()
    result = {}
    pattern = r'"([a-z0-9]+)": struct\(\n\s+integrity = "sha256-([^"]+)",\n\s+strip_prefix = "([^"]+)",\n\s+urls = \[(.*?)\],'
    for name, integrity, strip_prefix, urls in re.findall(pattern, text, re.DOTALL):

        sha256 = base64.b64decode(integrity).hex()
        result[name] = (re.findall(r'"([^"]+)"', urls), strip_prefix, sha256)
    return result


def _deltas(version):
    """Component -> deltas of `version` (deltas/<version>.bzl, see deltas/README.md)."""
    path = os.path.join(_HERE, "deltas", version + ".bzl")
    if not os.path.exists(path):
        return {}
    with open(path) as f:
        text = f.read()
    return ast.literal_eval(text[text.index("DELTAS = ") + len("DELTAS = "):].strip())


def _remap(path, remaps):
    for old, new in remaps.items():
        if path == old or path.startswith(old + "/"):
            return new + path[len(old):]
    return path


def _apply(names, deltas):
    """The files an overlay names once the deltas are applied (as the repository rule does)."""
    remaps = deltas.get("remap", {})
    renames = deltas.get("rename", {})
    removed = set(deltas.get("remove", []))
    result = {_remap(renames.get(path, path), remaps) for path in names if path not in removed}
    for paths in deltas.get("add", {}).values():
        result.update(_remap(renames.get(path, path), remaps) for path in paths if path.endswith(_NAMED_EXTENSIONS))
    return result


def _snippet_names(version, component):
    """Files named by the BUILD snippets that the deltas of `version` append."""
    result = set()
    directory = os.path.join(_HERE, "deltas", version, component)
    if os.path.isdir(directory):
        for name in os.listdir(directory):
            with open(os.path.join(directory, name)) as f:
                # Outputs of the snippet (`out = "..."`) are generated, not upstream files
                text = re.sub(r'(?m)^\s*out = .*$', "", f.read())
                for path in re.findall(r'"([^"\s*$:@]+)"', text):
                    if path.endswith(_NAMED_EXTENSIONS):
                        result.add(os.path.normpath(path))
    return result


def _glob_patterns(component, version=None):
    """The glob patterns of the overlay (and of the snippets of `version`)."""
    patterns = set()
    directories = [os.path.join(_HERE, "overlays", component)]
    if version:
        directories.append(os.path.join(_HERE, "deltas", version, component))
    for overlay in directories:
        for directory, _, files in os.walk(overlay):
            for name in files:
                if name == "overlay.BUILD.bazel" or name.endswith((".bzl", ".bazel")):
                    with open(os.path.join(directory, name)) as f:
                        patterns.update(re.findall(r'"([^"\s$:@]*\*[^"\s$:@]*)"', f.read()))
    return patterns


def _glob_regex(pattern):
    """A Bazel glob pattern as a regular expression (`**/` spans directories, `*` does not)."""
    result = ""
    i = 0
    while i < len(pattern):
        if pattern.startswith("**/", i):
            result += "(?:.*/)?"
            i += 3
        elif pattern.startswith("**", i):
            result += ".*"
            i += 2
        elif pattern[i] == "*":
            result += "[^/]*"
            i += 1
        else:
            result += re.escape(pattern[i])
            i += 1
    return re.compile(result + "$")


_FILES = {}


def _files(tree):
    """All files of a source tree, relative to it (cached)."""
    if tree not in _FILES:
        result = []
        for directory, _, files in os.walk(tree):
            rel = os.path.relpath(directory, tree)
            result.extend(name if rel == "." else rel + "/" + name for name in files)
        _FILES[tree] = result
    return _FILES[tree]


def _globbed(tree, patterns):
    """Files of `tree` that the glob patterns match (excludes are ignored)."""
    if not patterns:
        return set()
    combined = re.compile("|".join("(?:{})".format(_glob_regex(p).pattern) for p in sorted(patterns)))
    return {path for path in _files(tree) if combined.match(path)}


def _base_version():
    with open(os.path.join(_HERE, "versions.bzl")) as f:
        return re.search(r'SOURCES = \{\n\s+"([0-9.]+)"', f.read()).group(1)


def _extract(cache, version, component, source):
    """Extracts the source archive of a component (once) and returns its directory."""
    urls, strip_prefix, sha256 = source
    root = os.path.join(cache, version, component)
    tree = os.path.join(root, strip_prefix)
    if os.path.isdir(tree):
        return tree
    os.makedirs(root, exist_ok=True)
    archive = os.path.join(root, "archive")
    for url in urls:
        try:
            request = urllib.request.Request(url, headers={"User-Agent": "rules_qt-check-drift"})
            with urllib.request.urlopen(request, timeout=600) as response, open(archive, "wb") as f:
                f.write(response.read())
            break
        except OSError:
            continue
    else:
        raise RuntimeError("cannot download {} {}".format(component, version))
    with open(archive, "rb") as f:
        if hashlib.sha256(f.read()).hexdigest() != sha256:
            raise RuntimeError("wrong SHA-256 for {} {}".format(component, version))
    with tarfile.open(archive) as tar:
        tar.extractall(root, filter="data")
    os.remove(archive)
    return tree


def _cmake_sources(tree):
    """Source files named in the CMake files of a source tree (paths relative to the tree)."""
    result = set()
    for directory, _, files in os.walk(tree):
        rel = os.path.relpath(directory, tree)
        parts = rel.split(os.sep)
        if any(skip in "/" + rel + "/" for skip in _SKIP_DIRS) or "3rdparty" in parts:
            continue
        if any(platform in parts for platform in _SKIP_PLATFORMS):
            continue
        for name in files:
            if name != "CMakeLists.txt" and not name.endswith(".cmake"):
                continue
            with open(os.path.join(directory, name), errors="replace") as f:
                for line in f:
                    for token in re.findall(r"[\w./+-]+", line.split("#")[0]):
                        if token.endswith(_SOURCE_EXTENSIONS):
                            result.add(os.path.normpath(os.path.join(rel, token)))
    return result


def _drop(text, targets):
    """`text` (a BUILD file) without the top-level calls named `targets` (as the repository rule drops them)."""
    if not targets:
        return text
    names = {'    name = "{}",'.format(target) for target in targets}
    result, start, marked = [], None, False
    for line in text.split("\n"):
        if start is None and line and not line.startswith((" ", "#", ")")) and line.endswith("("):
            start, marked = len(result), False
        elif start is not None and line in names:
            marked = True
        result.append(line)
        if start is not None and line == ")":
            if marked:
                result = result[:start]
            start = None
    return "\n".join(result)


def _overlay_names(component, drop=()):
    """Files that the overlay of a component names (quoted paths, all its BUILD and .bzl files)."""
    result = set()
    overlay = os.path.join(_HERE, "overlays", component)
    for directory, _, files in os.walk(overlay):
        for name in files:
            if name != "overlay.BUILD.bazel" and not name.endswith(".bzl"):
                continue
            prefix = os.path.relpath(directory, overlay)
            with open(os.path.join(directory, name)) as f:
                text = f.read()
            if prefix == "." and name == "overlay.BUILD.bazel":
                text = _drop(text, drop)
            if True:
                for path in re.findall(r'"([^"\s*$:@]+)"', text):
                    if path.endswith(_NAMED_EXTENSIONS):
                        result.add(os.path.normpath(os.path.join(prefix, path)))
    return result


_MOC_MACROS = re.compile(r"^\s*(Q_OBJECT|Q_GADGET|Q_GADGET_EXPORT|Q_NAMESPACE|Q_NAMESPACE_EXPORT)\b", re.M)


def _needs_moc(path):
    with open(path, errors="replace") as f:
        return bool(_MOC_MACROS.search(f.read()))


def _overlay_lines(component):
    """Quoted list entries of the overlay -> the attributes (or variables) of the lines naming them.

    The attribute of a line is tracked as the repository rule does (see repositories.bzl).
    """
    attributes = {}
    overlay = os.path.join(_HERE, "overlays", component)
    for directory, _, files in os.walk(overlay):
        for name in files:
            if name == "overlay.BUILD.bazel" or name.endswith(".bzl"):
                attribute = ""
                with open(os.path.join(directory, name)) as f:
                    for line in f:
                        stripped = line.strip()
                        indent = line[:len(line) - len(line.lstrip())]
                        if " = " in stripped and indent in ("", "    "):
                            attribute = stripped.split(" = ", 1)[0]
                        m = re.fullmatch(r'"([^"]+)",', stripped)
                        if m:
                            attributes.setdefault(m.group(1), []).append(attribute)
    return attributes


def _cmake_mentions(tree, path):
    """(CMake file, line) of the CMake files that name `path` (relative to their directory)."""
    result = []
    directory = os.path.dirname(path)
    while True:
        cmake = os.path.join(tree, directory, "CMakeLists.txt")
        if os.path.exists(cmake):
            rel = os.path.relpath(path, directory) if directory else path
            with open(cmake, errors="replace") as f:
                for number, line in enumerate(f):
                    if re.search(r"(^|[\s/\"])" + re.escape(rel) + r"($|[\s\")])", line.split("#")[0]):
                        result.append((directory, cmake, number))
        if not directory:
            return result
        directory = os.path.dirname(directory)


def _anchor(tree, path, counts, wanted, attribute=None):
    """A file named once in the overlay, next to `path` in the same CMake file (or None).

    With `attribute`, a file named once in that attribute also qualifies (`<attribute>:<path>`).
    """
    best = None
    for directory, cmake, number in _cmake_mentions(tree, path):
        with open(cmake, errors="replace") as f:
            lines = f.readlines()
        for other_number, line in enumerate(lines):
            for token in re.findall(r"[\w./+-]+", line.split("#")[0]):
                if not wanted(token):
                    continue
                candidate = os.path.normpath(os.path.join(directory, token))
                where = counts.get(candidate, [])
                if len(where) == 1:
                    anchor = candidate
                elif attribute and where.count(attribute) == 1:
                    anchor = attribute + ":" + candidate
                else:
                    continue
                distance = abs(other_number - number)
                if best is None or distance < best[0]:
                    best = (distance, anchor)
    return best[1] if best else None


def _suggest(tree, base_tree, component, new):
    """`add` deltas for new sources and for headers that need moc now."""
    counts = _overlay_lines(component)
    globbed = _globbed(tree, _glob_patterns(component))
    add = {}
    unplaced = []
    for path in new:
        if path in globbed:
            continue
        anchor = _anchor(tree, path, counts, lambda t: t.endswith(_SOURCE_EXTENSIONS))
        if anchor:
            add.setdefault(anchor, []).append(path)
        else:
            unplaced.append(path)

    # Headers of the built sources that need moc, but no list names them
    built = set(counts) | set(new)
    for source in sorted(built):
        if not source.endswith(_SOURCE_EXTENSIONS):
            continue
        stem = os.path.splitext(source)[0]
        for header in (stem + ".h", stem + "_p.h"):
            full = os.path.join(tree, header)
            if header in counts or not os.path.exists(full) or not _needs_moc(full):
                continue
            base = os.path.join(base_tree, header)
            if os.path.exists(base) and _needs_moc(base) and source not in new:
                continue  # moc'ed in the base version already (e.g. through a glob)
            def is_moc_header(token, directory=os.path.dirname(header)):
                full = os.path.join(tree, directory, token)
                return token.endswith(".h") and os.path.exists(full) and _needs_moc(full)

            anchor = _anchor(tree, header, counts, is_moc_header, attribute="moc_hdrs")
            if anchor:
                add.setdefault(anchor, []).append(header)
            else:
                unplaced.append(header + " (moc)")
    return add, unplaced


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("version")
    parser.add_argument("components", nargs="*")
    parser.add_argument("--base", default=_base_version())
    parser.add_argument("--cache", default=os.path.join(os.environ.get("XDG_CACHE_HOME", os.path.expanduser("~/.cache")), "rules_qt_check_drift"))
    parser.add_argument("--verbose", action="store_true", help="List the files, not only their number.")
    parser.add_argument("--suggest", action="store_true", help="Print `add` deltas that place the new files next to their CMake siblings.")
    args = parser.parse_args()

    base_sources = _sources(args.base)
    sources = _sources(args.version)
    components = args.components or sorted(c for c in sources if c in base_sources and os.path.isdir(os.path.join(_HERE, "overlays", c)))

    with concurrent.futures.ThreadPoolExecutor(8) as pool:
        trees = {}
        for version, table in ((args.base, base_sources), (args.version, sources)):
            for component in components:
                trees[(version, component)] = pool.submit(_extract, args.cache, version, component, table[component])
        trees = {key: future.result() for key, future in trees.items()}

    print("Qt {} compared with the overlays (written for Qt {}):".format(args.version, args.base))
    print("{:20} {:>8} {:>8}".format("component", "missing", "new"))
    total = 0
    for component in components:
        base_tree = trees[(args.base, component)]
        tree = trees[(args.version, component)]
        deltas = _deltas(args.version).get(component, {})
        remaps = deltas.get("remap", {})
        named_base = _overlay_names(component)
        named = _apply(_overlay_names(component, deltas.get("drop", [])), deltas) | _snippet_names(args.version, component)
        named_base_all = named_base | _globbed(base_tree, _glob_patterns(component))
        named_all = named | _globbed(tree, _glob_patterns(component, args.version))

        # Named files that exist upstream in the base version, but not in this one (generated files are skipped)
        suffixes = {path.split("/", i)[-1] for path in _files(tree) for i in range(path.count("/") + 1)}
        missing = sorted(
            path for path in named
            if not os.path.exists(os.path.join(tree, path)) and (
                os.path.exists(os.path.join(base_tree, path)) if path in named_base
                # Added paths may be relative to a prefix that the overlay prepends (e.g. shiboken6)
                else path not in suffixes
            )
        )
        unnamed_in_base = {_remap(path, remaps) for path in _cmake_sources(base_tree) - named_base_all}
        new = sorted(
            path for path in _cmake_sources(tree) - named_all - unnamed_in_base
            if os.path.exists(os.path.join(tree, path)) and not any(p in path.split("/") for p in _SKIP_PLATFORMS)
        )
        total += len(missing) + len(new)
        print("{:20} {:>8} {:>8}".format(component, len(missing), len(new)))
        if args.verbose:
            for path in missing:
                print("    - " + path)
            for path in new:
                print("    + " + path)
        if args.suggest:
            add, unplaced = _suggest(tree, base_tree, component, new)
            print('    "add": {')
            for anchor in sorted(add):
                print('        "{}": ['.format(anchor))
                for path in sorted(add[anchor]):
                    print('            "{}",'.format(path))
                print("        ],")
            print("    },")
            for path in unplaced:
                print("    # no anchor: " + path)
    print("{:20} {:>17}".format("total", total))
    sys.exit(1 if total else 0)


if __name__ == "__main__":
    main()
