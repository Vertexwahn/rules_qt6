"""Rule for packaging shiboken6 and PySide6 into self-contained PEP 427 wheels."""

def _is_shared_lib(f):
    name = f.basename
    return (
        name.endswith(".so") or
        ".so." in name or
        name.endswith(".dylib") or
        name.endswith(".dll")
    )

def _is_ext_module(f):
    return f.basename.endswith(".abi3.so") or f.basename.endswith(".pyd")

def _pyside_wheel_impl(ctx):
    pkg = ctx.attr.package_name
    dist = ctx.attr.dist_name
    ver = ctx.attr.version
    plat = ctx.attr.platform_tag
    out = ctx.actions.declare_file("{}-{}-cp39-abi3-{}.whl".format(dist, ver, plat))

    # Collect all files from the py_library's runfiles (sources, extension
    # modules, stubs, and transitive shared libraries).
    runfiles = ctx.attr.package[DefaultInfo].default_runfiles.files.to_list()
    direct_files = ctx.attr.package[DefaultInfo].files.to_list()
    all_files = depset(direct_files + runfiles).to_list()

    args = ctx.actions.args()
    args.add("--output", out.path)
    args.add("--dist-name", dist)
    args.add("--package-name", pkg)
    args.add("--version", ver)
    args.add("--platform-tag", plat)
    for req in ctx.attr.requires_dist:
        args.add("--requires-dist", req)

    inputs = []
    pkg_marker = "/" + pkg + "/"
    seen_pkg = {}
    for f in all_files:
        p = f.short_path
        # Skip files belonging to sibling packages (e.g. shiboken6 when building PySide6 wheel).
        if ctx.attr.exclude_packages:
            skip = False
            for ex in ctx.attr.exclude_packages:
                if ("/" + ex + "/") in ("/" + p) and not _is_shared_lib(f):
                    skip = True
                    break
            if skip:
                continue

        # Files under `<pkg>/...` go into the wheel at `<pkg>/...`.
        idx = ("/" + p).find(pkg_marker)
        if idx >= 0 and not (f.basename.startswith("lib") and _is_shared_lib(f)):
            rel = ("/" + p)[idx + 1:]
            # Ignore Bazel _solib_* symlinks when placing package files.
            if "/_solib_" not in ("/" + p) and rel not in seen_pkg:
                seen_pkg[rel] = True
                args.add("--pkg-file", "{}={}".format(rel, f.path))
                inputs.append(f)
                continue

        # Transitive shared libraries (Qt *_shared, libshiboken, libpyside, ...)
        # go directly into `<pkg>/<basename>` unless they are extension modules
        # of another package.
        if _is_shared_lib(f) and not _is_ext_module(f):
            args.add("--shlib", f.path)
            inputs.append(f)

    ctx.actions.run(
        executable = ctx.executable._builder,
        arguments = [args],
        inputs = depset(inputs),
        outputs = [out],
        mnemonic = "PySideWheel",
        progress_message = "Building wheel {}".format(out.basename),
    )
    return [DefaultInfo(files = depset([out]))]

def wheel_platform_tag():
    """Returns a select() resolving to the PEP 425 platform tag for the target."""
    return select({
        Label("//:wheel_linux_x86_64"): "manylinux_2_34_x86_64",
        Label("//:wheel_linux_aarch64"): "manylinux_2_34_aarch64",
        Label("//:wheel_macos_arm64"): "macosx_14_0_arm64",
        Label("//:wheel_macos_x86_64"): "macosx_14_0_x86_64",
        Label("//:wheel_windows_x86_64"): "win_amd64",
        Label("//:wheel_windows_arm64"): "win_arm64",
        "//conditions:default": "any",
    })

pyside_wheel = rule(
    implementation = _pyside_wheel_impl,
    doc = "Packages a shiboken6 or PySide6 py_library and its shared libraries into a PEP 427 wheel.",
    attrs = {
        "dist_name": attr.string(mandatory = True),
        "exclude_packages": attr.string_list(default = []),
        "package": attr.label(mandatory = True),
        "package_name": attr.string(mandatory = True),
        "platform_tag": attr.string(mandatory = True),
        "requires_dist": attr.string_list(default = []),
        "version": attr.string(mandatory = True),
        "_builder": attr.label(
            default = Label("//:build_wheel"),
            executable = True,
            cfg = "exec",
        ),
    },
)
