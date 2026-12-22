"""Builds a self-contained PEP 427 wheel (.whl) from a Bazel py_library.

Collects the Python package files, extension modules, and all transitive
shared libraries into the package directory, rewrites Linux ELF DT_RUNPATH /
DT_RPATH entries in-place to `$ORIGIN` so the wheel has no Bazel `_solib_*`
references, and writes standard `.dist-info/{METADATA,WHEEL,RECORD}`.
"""

import argparse
import base64
import hashlib
import os
import struct
import zipfile


def _rewrite_elf_rpath_to_origin(data: bytes) -> bytes:
    """Rewrites ELF64 DT_RUNPATH/DT_RPATH strings in-place to `$ORIGIN`.

    Every Bazel-built shared library has a long `_solib_*` RUNPATH/RPATH
    entry in `.dynstr`, so overwriting it in-place with `$ORIGIN\\0` never
    needs to grow the binary or invoke external tools like patchelf.
    """
    if len(data) < 64 or data[:4] != b"\x7fELF":
        return data
    ei_class, ei_data = data[4], data[5]
    if ei_class != 2:  # ELF64 only
        return data
    endian = "<" if ei_data == 1 else ">"

    e_shoff = struct.unpack_from(endian + "Q", data, 40)[0]
    e_shentsize, e_shnum = struct.unpack_from(endian + "HH", data, 58)
    if e_shoff == 0 or e_shnum == 0:
        return data

    # Locate SHT_DYNAMIC (6) section and its linked string table (.dynstr).
    dyn_sh = None
    sh_entries = []
    for i in range(e_shnum):
        off = e_shoff + i * e_shentsize
        if off + 64 > len(data):
            break
        sh_type = struct.unpack_from(endian + "I", data, off + 4)[0]
        sh_offset, sh_size = struct.unpack_from(endian + "QQ", data, off + 24)
        sh_link = struct.unpack_from(endian + "I", data, off + 40)[0]
        sh_entries.append((sh_type, sh_offset, sh_size, sh_link))
        if sh_type == 6:
            dyn_sh = (sh_offset, sh_size, sh_link)

    if dyn_sh is None:
        return data
    dyn_off, dyn_size, str_idx = dyn_sh
    if str_idx >= len(sh_entries):
        return data
    _, str_off, str_size, _ = sh_entries[str_idx]

    buf = bytearray(data)
    replacement = b"$ORIGIN\x00"
    for pos in range(dyn_off, dyn_off + dyn_size - 15, 16):
        d_tag, d_val = struct.unpack_from(endian + "qQ", buf, pos)
        if d_tag == 0:  # DT_NULL
            break
        if d_tag in (15, 29):  # DT_RPATH (15) or DT_RUNPATH (29)
            s_start = str_off + d_val
            s_end = buf.find(b"\x00", s_start, str_off + str_size)
            if s_end < 0:
                continue
            orig_len = s_end - s_start + 1  # includes trailing NUL
            if orig_len >= len(replacement):
                buf[s_start : s_start + len(replacement)] = replacement
                # Zero remaining bytes of the old string so no build paths leak.
                for k in range(s_start + len(replacement), s_end + 1):
                    buf[k] = 0
    return bytes(buf)


def _is_shared_lib(name: str) -> bool:
    return (
        name.endswith(".so")
        or ".so." in name
        or name.endswith(".dylib")
        or name.endswith(".dll")
    )


def _record_entry(arcname: str, data: bytes) -> str:
    digest = base64.urlsafe_b64encode(hashlib.sha256(data).digest()).rstrip(b"=").decode("ascii")
    return f"{arcname},sha256={digest},{len(data)}"


def _add_file(zf: zipfile.ZipFile, arcname: str, data: bytes, records: list, executable: bool = False):
    info = zipfile.ZipInfo(arcname, date_time=(1980, 1, 1, 0, 0, 0))
    info.compress_type = zipfile.ZIP_DEFLATED
    info.external_attr = (0o755 if executable else 0o644) << 16
    zf.writestr(info, data)
    records.append(_record_entry(arcname, data))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", required=True)
    parser.add_argument("--dist-name", required=True)
    parser.add_argument("--package-name", required=True)
    parser.add_argument("--version", required=True)
    parser.add_argument("--platform-tag", required=True)
    parser.add_argument("--requires-dist", action="append", default=[])
    parser.add_argument("--pkg-file", action="append", default=[],
                        help="arcname=src_path pairs for files inside the package")
    parser.add_argument("--shlib", action="append", default=[],
                        help="shared library paths to bundle into <package_name>/")
    args = parser.parse_args()

    dist_info = f"{args.dist_name}-{args.version}.dist-info"
    records = []
    added = set()

    with zipfile.ZipFile(args.output, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        # 1. Package files (Python sources, stubs, extension modules).
        for spec in sorted(set(args.pkg_file)):
            arcname, src = spec.split("=", 1)
            if arcname in added:
                continue
            added.add(arcname)
            with open(src, "rb") as f:
                data = f.read()
            is_ext = arcname.endswith((".so", ".pyd", ".dylib", ".dll"))
            if arcname.endswith(".so"):
                data = _rewrite_elf_rpath_to_origin(data)
            _add_file(zf, arcname, data, records, executable=is_ext)

        # 2. Transitive shared libraries placed directly in <package_name>/.
        for src in sorted(args.shlib):
            base = os.path.basename(src)
            if not _is_shared_lib(base):
                continue
            arcname = f"{args.package_name}/{base}"
            if arcname in added:
                continue
            added.add(arcname)
            with open(src, "rb") as f:
                data = f.read()
            if base.endswith(".so") or ".so." in base:
                data = _rewrite_elf_rpath_to_origin(data)
            _add_file(zf, arcname, data, records, executable=True)

        # 3. PEP 427 .dist-info metadata.
        metadata_lines = [
            "Metadata-Version: 2.1",
            f"Name: {args.dist_name}",
            f"Version: {args.version}",
            "Requires-Python: >=3.9",
        ]
        for req in args.requires_dist:
            metadata_lines.append(f"Requires-Dist: {req}")
        metadata = ("\n".join(metadata_lines) + "\n").encode("utf-8")
        _add_file(zf, f"{dist_info}/METADATA", metadata, records)

        wheel_tag = f"cp39-abi3-{args.platform_tag}"
        wheel_meta = (
            "Wheel-Version: 1.0\n"
            "Generator: rules_qt\n"
            "Root-Is-Purelib: false\n"
            f"Tag: {wheel_tag}\n"
        ).encode("utf-8")
        _add_file(zf, f"{dist_info}/WHEEL", wheel_meta, records)

        record_arcname = f"{dist_info}/RECORD"
        records.append(f"{record_arcname},,")
        record_bytes = ("\n".join(records) + "\n").encode("utf-8")
        info = zipfile.ZipInfo(record_arcname, date_time=(1980, 1, 1, 0, 0, 0))
        info.compress_type = zipfile.ZIP_DEFLATED
        info.external_attr = 0o644 << 16
        zf.writestr(info, record_bytes)


if __name__ == "__main__":
    main()
