"""Repository rules of the `build` extension: Qt components built from source."""

# Overlay files are stored under this name, so they do not become packages of rules_qt itself
_OVERLAY_BUILD_FILE = "overlay.BUILD.bazel"

def _version_bzl(version):
    major, minor, patch = [int(part) for part in version.split(".")]
    return "\n".join([
        '"""Qt version of this repository (written by rules_qt)."""',
        "",
        'QT_VERSION = "{}"'.format(version),
        "QT_VERSION_MAJOR = {}".format(major),
        "QT_VERSION_MINOR = {}".format(minor),
        "QT_VERSION_PATCH = {}".format(patch),
        "QT_VERSION_TUPLE = ({}, {}, {})".format(major, minor, patch),
        'QT_VERSION_MAJOR_MINOR = "{}.{}"'.format(major, minor),
        "",
    ])

def _apply_deltas(rctx, files, deltas):
    """Applies the line deltas of a Qt version (see deltas/README.md) to the overlay files.

    Paths are matched as the quoted list entries of the overlay (`"path",`). Every delta must
    match: one that no longer does means the overlay or the deltas went stale.
    """
    remove = {'"{}",'.format(path): path for path in deltas.get("remove", [])}
    rename = {'"{}"'.format(old): '"{}"'.format(new) for old, new in deltas.get("rename", {}).items()}
    rename.update(deltas.get("replace", {}))
    # Anchor -> lines to add. An anchor `<attribute>:<path>` only matches in that attribute (or
    # top-level variable), e.g. `moc_hdrs:src/foo_p.h` when `hdrs` names the header too.
    add = {}  # line -> {attribute: (anchor as written, lines to add)}
    for anchor, paths in deltas.get("add", {}).items():
        attribute, path = "", anchor
        if ":" in anchor and not anchor.startswith((":", "@")):
            attribute, path = anchor.split(":", 1)
        add.setdefault('"{}",'.format(path), {})[attribute] = (anchor, ['"{}",'.format(p) for p in paths])
    lines = deltas.get("lines", {})
    if not (remove or rename or add or lines):
        return
    anchors = [anchor for by_attribute in add.values() for anchor, _ in by_attribute.values()]
    matches = {key: 0 for key in list(remove) + list(rename) + anchors + list(lines)}
    for target in files:
        content = rctx.read(target).replace("\r\n", "\n")
        result = []
        changed = False
        attribute = ""
        for line in content.split("\n"):
            stripped = line.strip()
            indent = line[:len(line) - len(line.lstrip())]
            if " = " in stripped and (indent == "    " or not indent):
                attribute = stripped.split(" = ", 1)[0]
            if stripped in remove:
                matches[stripped] += 1
                changed = True
                continue
            if stripped in lines:
                matches[stripped] += 1
                result.extend(lines[stripped])
                changed = True
            for old, new in rename.items():
                if old in line:
                    matches[old] += 1
                    line = line.replace(old, new)
                    changed = True
            result.append(line)
            for qualifier in ([""] + [attribute] if attribute else [""]):
                anchor, entries = add.get(stripped, {}).get(qualifier, (None, None))
                if anchor:
                    matches[anchor] += 1
                    result.extend([indent + entry for entry in entries])
                    changed = True
        if changed:
            rctx.delete(target)
            rctx.file(target, "\n".join(result), executable = False)
    stale = [key for key, count in matches.items() if count == 0]
    if stale:
        fail("{}: these deltas match nothing in the overlay: {}".format(rctx.name, ", ".join(sorted(stale))))
    ambiguous = [anchor for anchor in anchors if matches[anchor] > 1]
    if ambiguous:
        fail("{}: these anchors of added paths match several lines, choose unique ones: {}".format(rctx.name, ", ".join(sorted(ambiguous))))

def _drop_and_append(rctx, deltas, append):
    """Drops whole targets from the root BUILD file, or appends the snippets of the deltas.

    Targets are dropped before the other deltas apply (so their lines cannot be anchors), and
    snippets are appended after them. A target is dropped by name: the top-level call (from its
    `rule(` line to its closing `)` line, as buildifier formats them) that has the line
    `    name = "<target>",`.
    """
    drop = [] if append else deltas.get("drop", [])
    append = deltas.get("append", []) if append else []
    if not drop and not append:
        return
    lines = rctx.read("BUILD.bazel").replace("\r\n", "\n").split("\n")
    names = {'    name = "{}",'.format(target): target for target in drop}
    dropped = {}
    result = []
    start = None
    marked = False
    for line in lines:
        if start == None and line and not line.startswith((" ", "#", ")")) and line.endswith("("):
            start = len(result)
            marked = False
        elif start != None and line in names:
            marked = True
            dropped[names[line]] = True
        result.append(line)
        if start != None and line == ")":
            if marked:
                result = result[:start]
            start = None
    missing = [target for target in drop if target not in dropped]
    if missing:
        fail("{}: these targets to drop do not exist in the overlay: {}".format(rctx.name, ", ".join(missing)))
    snippets = {label.name.split("/")[-1]: label for label in rctx.attr.delta_files}
    for name in append:
        if name not in snippets:
            fail("{}: the snippet '{}' of the deltas is missing".format(rctx.name, name))
        result.append("")
        result.append(rctx.read(snippets[name]))
    rctx.delete("BUILD.bazel")
    rctx.file("BUILD.bazel", "\n".join(result), executable = False)

def _copy_overlay(rctx, overlay):
    """Links the files of the overlay directory into the repository (overriding upstream files).

    Returns the BUILD and .bzl files, which the deltas apply to.
    """
    files = []

    # (directory, its path in the repository); Starlark has no recursion
    directories = [(overlay, "")]
    for _ in range(1000000):
        if not directories:
            break
        directory, destination = directories.pop()
        for entry in directory.readdir():
            name = entry.basename

            # Patches are applied, not copied
            if not destination and name == "patches":
                continue
            if entry.is_dir:
                directories.append((entry, destination + name + "/"))
                continue
            target = destination + ("BUILD.bazel" if name == _OVERLAY_BUILD_FILE else name)
            rctx.delete(target)
            rctx.symlink(entry, target)
            if name == _OVERLAY_BUILD_FILE or name.endswith(".bzl"):
                files.append(target)
    return files

_HUB_SKIP_RULES = {
    "config_setting(": True,
    "exports_files(": True,
    "license(": True,
    "load(": True,
    "package(": True,
    "platform(": True,
    "qt_license(": True,
    "toolchain(": True,
}

def _extract_quoted(line):
    q1 = line.find('"')
    if q1 < 0:
        return None
    q2 = line.find('"', q1 + 1)
    if q2 < 0:
        return None
    return line[q1 + 1:q2]

def _extract_hub_targets(text, drop):
    """Extracts public target names (and macro-generated plugin/generated targets) from a BUILD file."""
    text = text.replace("\r\n", "\n")
    drop_set = {t: True for t in drop}
    targets = []
    seen = {}

    def add(name, testonly):
        if not name or name.startswith("_") or name in seen:
            return
        seen[name] = True
        targets.append((name, testonly))

    rule_head = None
    block_name = None
    block_plugins = []
    block_testonly = False
    block_private = False

    for line in text.split("\n"):
        if rule_head == None:
            if line and not line.startswith((" ", "#", ")", "\t", "[")) and line.endswith("("):
                rule_head = line
                block_name = None
                block_plugins = []
                block_testonly = line.endswith("_test(") or line == "test_suite("
                block_private = False
            continue

        stripped = line.strip()
        if line.startswith('    name = "'):
            block_name = _extract_quoted(line)
        elif stripped.startswith('plugin_target = "'):
            p = _extract_quoted(stripped)
            if p:
                block_plugins.append(p)
        elif stripped.startswith('"plugin_target": "'):
            p = _extract_quoted(stripped[len('"plugin_target":'):])
            if p:
                block_plugins.append(p)
        elif stripped == "testonly = True,":
            block_testonly = True
        elif '"//visibility:private"' in line:
            block_private = True

        if line == ")":
            if not block_private and rule_head not in _HUB_SKIP_RULES and block_name and block_name not in drop_set:
                add(block_name, block_testonly)
                for p in block_plugins:
                    add(p, block_testonly)
                if rule_head == "pyside_module(":
                    add(block_name + "_generated", block_testonly)
            rule_head = None

    return targets

def _generate_hub_subpackages(rctx):
    """Generates @qt//<component>/BUILD.bazel alias subpackages for every requested component."""
    if not rctx.attr.hub_components:
        return
    hub_deltas = json.decode(rctx.attr.hub_deltas)
    snippets_by_key = {}
    for label in rctx.attr.hub_delta_files:
        # Label path ends with <version>/<component>/<snippet>
        parts = label.name.split("/")
        if len(parts) >= 2:
            snippets_by_key[parts[-2] + "/" + parts[-1]] = label

    qt_minor = int(rctx.attr.version.split(".")[1])
    for comp, overlay_label in zip(rctx.attr.hub_components, rctx.attr.hub_overlays):
        if comp == "qtwayland" and qt_minor < 10:
            rctx.file(comp + "/BUILD.bazel", "# qtwayland requires Qt >= 6.10\n", executable = False)
            continue
        comp_deltas = hub_deltas.get(comp, {})
        base_text = rctx.read(overlay_label)
        targets = _extract_hub_targets(base_text, comp_deltas.get("drop", []))
        seen_names = {name: True for name, _ in targets}
        for snippet in comp_deltas.get("append", []):
            key = comp + "/" + snippet
            if key in snippets_by_key:
                for name, testonly in _extract_hub_targets(rctx.read(snippets_by_key[key]), []):
                    if name not in seen_names:
                        seen_names[name] = True
                        targets.append((name, testonly))
        lines = [
            "# Hub aliases for @{} (generated by rules_qt)".format(comp),
            "",
        ]
        if comp == "pyside6":
            lines.extend([
                'load("@pyside6//:pyside.bzl", "BUILT_MODULES")',
                "",
            ])
        lines.extend([
            'package(default_visibility = ["//visibility:public"])',
            "",
        ])
        for name, testonly in targets:
            lines.append("alias(")
            lines.append('    name = "{}",'.format(name))
            lines.append('    actual = "@{}//:{}",'.format(comp, name))
            if testonly:
                lines.append("    testonly = True,")
            lines.append(")")
            lines.append("")
        if comp == "pyside6":
            lines.extend([
                "[alias(",
                "    name = m,",
                '    actual = "@pyside6//:" + m,',
                ") for m in BUILT_MODULES]",
                "",
            ])
        rctx.file(comp + "/BUILD.bazel", "\n".join(lines), executable = False)

        if comp == "shiboken6":
            rctx.file(
                "shiboken6/shiboken6/BUILD.bazel",
                '\n'.join([
                    'package(default_visibility = ["//visibility:public"])',
                    "",
                    "alias(",
                    '    name = "shiboken6",',
                    '    actual = "@shiboken6//shiboken6",',
                    ")",
                    "",
                    "alias(",
                    '    name = "wheel",',
                    '    actual = "@shiboken6//shiboken6:wheel",',
                    ")",
                    "",
                ]),
                executable = False,
            )
            rctx.file(
                "shiboken6/sources/shiboken6/tests/BUILD.bazel",
                '\n'.join([
                    'package(default_visibility = ["//visibility:public"])',
                    "",
                    "test_suite(",
                    '    name = "tests",',
                    '    tags = ["manual"],',
                    '    tests = ["@shiboken6//sources/shiboken6/tests"],',
                    ")",
                    "",
                ]),
                executable = False,
            )
        elif comp == "pyside6":
            rctx.file(
                "pyside6/sources/pyside6/tests/BUILD.bazel",
                '\n'.join([
                    'package(default_visibility = ["//visibility:public"])',
                    "",
                    "test_suite(",
                    '    name = "tests",',
                    '    tags = ["manual"],',
                    '    tests = ["@pyside6//sources/pyside6/tests"],',
                    ")",
                    "",
                ]),
                executable = False,
            )

def _qt_src_repository_impl(rctx):
    if rctx.attr.urls:
        rctx.download_and_extract(
            url = rctx.attr.urls,
            integrity = rctx.attr.integrity,
            stripPrefix = rctx.attr.strip_prefix,
        )
    deltas = json.decode(rctx.attr.deltas)
    for old, new in deltas.get("remap", {}).items():
        if not rctx.path(new).exists:
            fail("{}: the remapped path '{}' does not exist (see extension/qt_src/deltas)".format(rctx.name, new))
        rctx.symlink(rctx.path(new), old)
    overlay = rctx.path(rctx.attr.overlay).dirname
    rctx.watch_tree(overlay)
    files = _copy_overlay(rctx, overlay)
    _drop_and_append(rctx, deltas, append = False)
    _apply_deltas(rctx, files, deltas)
    _drop_and_append(rctx, deltas, append = True)
    for patch in rctx.attr.patches:
        rctx.patch(patch, strip = 1)
    rctx.file("version.bzl", _version_bzl(rctx.attr.version))
    _generate_hub_subpackages(rctx)

qt_src_repository = repository_rule(
    implementation = _qt_src_repository_impl,
    doc = "A Qt component: its upstream source archive, the rules_qt overlay (BUILD files) and patches.",
    attrs = {
        "deltas": attr.string(
            default = "{}",
            doc = "JSON: how this Qt version differs from the one the overlay is written for (see deltas/README.md).",
        ),
        "delta_files": attr.label_list(doc = "The BUILD snippets that the deltas append (`append`)."),
        "hub_components": attr.string_list(doc = "For the @qt hub repo: components to expose as @qt//<component> subpackages."),
        "hub_delta_files": attr.label_list(doc = "For the @qt hub repo: appended delta snippets of hub_components."),
        "hub_deltas": attr.string(default = "{}", doc = "For the @qt hub repo: JSON map of component -> {drop, append}."),
        "hub_overlays": attr.label_list(doc = "For the @qt hub repo: overlay.BUILD.bazel labels matching hub_components."),
        "integrity": attr.string(doc = "Integrity of the source archive."),
        "overlay": attr.label(
            mandatory = True,
            doc = "The `" + _OVERLAY_BUILD_FILE + "` of the overlay: its directory is copied into the repository.",
        ),
        "patches": attr.label_list(doc = "Patches applied (with strip = 1) after the overlay."),
        "strip_prefix": attr.string(doc = "Prefix stripped from the source archive."),
        "urls": attr.string_list(doc = "Source archive URLs. Without URLs, the repository only consists of the overlay."),
        "version": attr.string(mandatory = True, doc = "Qt version, written to `version.bzl`."),
    },
)

def _qt_src_config_repository_impl(rctx):
    rctx.file("BUILD.bazel", rctx.attr.build_file_content)
    rctx.file("defs.bzl", rctx.attr.defs_bzl_content)
    rctx.symlink(rctx.attr._rules, "rules.bzl")

qt_src_config_repository = repository_rule(
    implementation = _qt_src_config_repository_impl,
    doc = "Switches rules_qt between prebuilt Qt and Qt built from source (see config.bzl).",
    attrs = {
        "build_file_content": attr.string(mandatory = True),
        "defs_bzl_content": attr.string(mandatory = True),
        "_rules": attr.label(default = "//extension/qt_src:rules.bzl.tpl"),
    },
)
