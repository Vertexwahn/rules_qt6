"""Deterministic replacement for libshiboken/embed/embedding_generator.py.

Writes the two headers that libshiboken/signature/signature_globals.cpp
includes:

  * signature_inc.h: a base64 encoded zip of the `shibokensupport` package
    and `signature_bootstrap.py`, as chunked C++ raw string literals.
  * signature_bootstrap_inc.h: `signature_bootstrap.py` as a byte array.

Upstream builds the zip with `python -m zipfile`, which records file
modification times, and optionally embeds .pyc files for one Python version.
Here entries are sorted and given a fixed timestamp, and sources are always
embedded (as upstream does for the limited API), so the output depends only on
the file contents.

Usage: embed_signature.py OUT_DIR BOOTSTRAP_PY SUPPORT_INIT_PY FILE...
FILE paths are stored relative to the directory containing the
`shibokensupport` package (the parent of SUPPORT_INIT_PY's directory).
"""

import base64
import io
import os
import sys
import zipfile

_EPOCH = (1980, 1, 1, 0, 0, 0)


def _zip(bootstrap, support_init, files):
    buf = io.BytesIO()
    base = os.path.dirname(os.path.dirname(os.path.normpath(support_init)))
    entries = {"signature_bootstrap.py": bootstrap}
    for f in files:
        entries[os.path.relpath(f, base).replace(os.sep, "/")] = f
    with zipfile.ZipFile(buf, "w", zipfile.ZIP_DEFLATED) as zf:
        for name in sorted(entries):
            info = zipfile.ZipInfo(name, date_time=_EPOCH)
            info.compress_type = zipfile.ZIP_DEFLATED
            info.external_attr = 0o644 << 16
            with open(entries[name], "rb") as fin:
                zf.writestr(info, fin.read())
    return buf.getvalue()


def _write_signature_inc(path, data):
    # Same format as embedding_generator._embed_file(): base64 lines in
    # blocks of 50, each block one raw string literal (MSVC limits literals
    # to 64k), terminated by an empty sentinel string.
    lines = base64.encodebytes(data).decode("ascii").splitlines()
    limit = 50
    blocks = len(lines) // limit + 1
    with open(path, "w", newline="\n") as out:
        out.write(
            "// This is a ZIP archive of all Python files in the directory\n"
            '//         "shiboken6/shibokenmodule/files.dir/shibokensupport/signature"\n'
            '// There is also a toplevel file "signature_bootstrap.py[c]" that will be\n'
            "// directly executed from C++ as a bootstrap loader.\n"
        )
        block = 0
        for idx, line in enumerate(lines):
            if idx % limit == 0:
                if block:
                    out.write(')"\n')
                comma = "," if block else ""
                block += 1
                out.write(f'\n{comma} // Block {block} of {blocks}\nR"(')
            else:
                out.write("\n")
            out.write(line.strip())
        out.write(')"\n\n/* Sentinel */, ""\n')


def _write_bootstrap_inc(path, bootstrap):
    with open(bootstrap, "rb") as fin:
        data = fin.read()
    compile(data, "signature_bootstrap.py", "exec")  # fail early on syntax errors
    with open(path, "w", newline="\n") as out:
        out.write(
            '\n/*\n * This is the file "signature_bootstrap.py" as a simple byte array.\n'
            " * It can be directly embedded without any further processing.\n"
            " * No .pyc file because '--LIMITED-API=yes'.\n */\n\n"
        )
        for i in range(0, len(data), 16):
            out.write("".join(f"{c:#4}," for c in data[i : i + 16]) + "\n")
        out.write("/* End Of File */\n")


def main(argv):
    out_dir, bootstrap, support_init, *files = argv[1:]
    _write_signature_inc(
        os.path.join(out_dir, "signature_inc.h"),
        _zip(bootstrap, support_init, files),
    )
    _write_bootstrap_inc(os.path.join(out_dir, "signature_bootstrap_inc.h"), bootstrap)


if __name__ == "__main__":
    main(sys.argv)
