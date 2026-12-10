"""Toolchain that provides the Qt tools: moc, rcc and uic, and for some rules repc, qmltyperegistrar and lconvert."""

QtToolchainInfo = provider(
    doc = "Information about how to invoke the Qt tools.",
    fields = {
        "files": "Files needed to run the tools given by the deprecated `*_cmd` attributes (depset)",
        "lconvert": "File of the translation converter (None if not available)",
        "metatypes": "Metatypes (JSON) of the Qt modules, for qmltyperegistrar (depset)",
        "moc": "File of the Meta-Object Compiler (None if `moc_cmd` is used)",
        "moc_path": "Path of the Meta-Object Compiler (None if not available)",
        "rcc": "File of the Resource Compiler (None if `rcc_cmd` is used)",
        "rcc_path": "Path of the Resource Compiler (None if not available)",
        "repc": "File of the Qt Remote Objects Compiler (None if not available)",
        "qmltyperegistrar": "File of the QML type registrar (None if not available)",
        "uic": "File of the User Interface Compiler (None if `uic_cmd` is used)",
        "uic_path": "Path of the User Interface Compiler (None if not available)",
    },
)

def _tool(ctx, name):
    file = getattr(ctx.file, name)
    if file:
        return file, file.path
    cmd = getattr(ctx.attr, name + "_cmd")
    return None, (ctx.expand_location(cmd, ctx.attr.data) if cmd else None)

def _optional_tool(files):
    """Returns the file of the tool, or None if this Qt installation lacks it."""
    return files[0] if files else None

def _qt_toolchain_impl(ctx):
    moc, moc_path = _tool(ctx, "moc")
    rcc, rcc_path = _tool(ctx, "rcc")
    uic, uic_path = _tool(ctx, "uic")
    return [platform_common.ToolchainInfo(
        qtinfo = QtToolchainInfo(
            files = depset(ctx.files.data),
            lconvert = _optional_tool(ctx.files.lconvert),
            metatypes = depset(ctx.files.metatypes),
            moc = moc,
            moc_path = moc_path,
            rcc = rcc,
            rcc_path = rcc_path,
            repc = _optional_tool(ctx.files.repc),
            qmltyperegistrar = _optional_tool(ctx.files.qmltyperegistrar),
            uic = uic,
            uic_path = uic_path,
        ),
    )]

qt_toolchain = rule(
    implementation = _qt_toolchain_impl,
    attrs = {
        "data": attr.label_list(allow_files = True, doc = "Files referenced by the deprecated `*_cmd` attributes."),
        "lconvert": attr.label(allow_files = True, cfg = "exec", doc = "Translation converter (for `qt_translations`), if the Qt installation has it."),
        "metatypes": attr.label_list(allow_files = True, doc = "Metatypes of the Qt modules (for `qt_qml_module`)."),
        "qmltyperegistrar": attr.label(allow_files = True, cfg = "exec", doc = "QML type registrar (for `qt_qml_module`), if the Qt installation has it."),
        "moc": attr.label(allow_single_file = True, cfg = "exec", doc = "Qt Meta-Object Compiler."),
        "moc_cmd": attr.string(doc = "Deprecated - use `moc`. Path of the Meta-Object Compiler."),
        "rcc": attr.label(allow_single_file = True, cfg = "exec", doc = "Qt Resource Compiler."),
        "rcc_cmd": attr.string(doc = "Deprecated - use `rcc`. Path of the Resource Compiler."),
        "repc": attr.label(allow_files = True, cfg = "exec", doc = "Qt Remote Objects Compiler (for `qt_repc`), if the Qt installation has it."),
        "uic": attr.label(allow_single_file = True, cfg = "exec", doc = "Qt User Interface Compiler."),
        "uic_cmd": attr.string(doc = "Deprecated - use `uic`. Path of the User Interface Compiler."),
    },
)

def register_qt_toolchains(name = "register_qt_toolchains"):
    native.register_toolchains(
        "@rules_qt//tools:qt_linux_toolchain",
        "@rules_qt//tools:qt_linux_aarch64_toolchain",
        "@rules_qt//tools:qt_windows_toolchain",
        "@rules_qt//tools:qt_osx_toolchain",
        "@rules_qt//tools:qt_osx_M1_toolchain",
    )
