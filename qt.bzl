"""Rules and macros to build Qt applications."""

load("@rules_cc//cc:cc_binary.bzl", "cc_binary")
load("@rules_cc//cc:cc_library.bzl", "cc_library")
load("@rules_cc//cc:cc_test.bzl", "cc_test")
load("@rules_cc//cc/common:cc_common.bzl", "cc_common")
load("@rules_cc//cc/common:cc_info.bzl", "CcInfo")
load("//extension/qt:qt_libraries.bzl", "qt_lib_define")
load("//extension/qt_src:macros.bzl", "QT_FROM_SOURCE", "qt_src_cc_binary", "qt_src_cc_test")

_TOOLCHAIN_TYPE = "@rules_qt//tools:toolchain_type"

def _qt_tool(ctx, name):
    """Returns the executable of the Qt tool `name` (moc, rcc or uic) and the files needed to run it."""
    info = ctx.toolchains[_TOOLCHAIN_TYPE].qtinfo
    executable = getattr(info, name, None) or getattr(info, name + "_path", None)
    if not executable:
        fail("The Qt toolchain does not provide `{}`".format(name))
    return executable, getattr(info, "files", None) or depset()

def _execution_requirements(ctx):
    return {tag: "1" for tag in ctx.attr.tags}

def _gen_ui_header(ctx):
    executable, tools = _qt_tool(ctx, "uic")
    ctx.actions.run(
        inputs = [ctx.file.ui_file],
        outputs = [ctx.outputs.ui_header],
        arguments = [ctx.file.ui_file.path, "-o", ctx.outputs.ui_header.path],
        executable = executable,
        tools = tools,
        execution_requirements = _execution_requirements(ctx),
        mnemonic = "QtUic",
        progress_message = "Generating %{output}",
    )
    return [OutputGroupInfo(ui_header = depset([ctx.outputs.ui_header]))]

gen_ui_header = rule(
    implementation = _gen_ui_header,
    attrs = {
        "ui_file": attr.label(allow_single_file = True, mandatory = True),
        "ui_header": attr.output(),
    },
    toolchains = [_TOOLCHAIN_TYPE],
)

def qt_ui_library(name, ui, deps, ui_header = None, target_compatible_with = [], **kwargs):
    """Compiles a QT UI file and makes a library for it.

    Args:
      name: A name for the rule.
      ui: The ui file to compile.
      deps: cc_library dependencies for the library.
      ui_header: The generated header (by default "ui_" and the path of `ui` without its extension).
      target_compatible_with: A list of constraint_values that must be satisfied by the target
        platform in order for this toolchain to be selected for a target building for that platform.
      **kwargs: extra args pass to cc_library
    """
    gen_ui_header(
        name = "%s_uic" % name,
        ui_file = ui,
        ui_header = ui_header or "ui_%s.h" % ui.split(".")[0],
        target_compatible_with = target_compatible_with,
        tags = kwargs.get("tags"),
    )
    cc_library(
        name = name,
        hdrs = [":%s_uic" % name],
        deps = deps,
        target_compatible_with = target_compatible_with,
        **kwargs
    )

def _gen_moc(ctx):
    executable, tools = _qt_tool(ctx, "moc")

    # moc preprocesses the header like a compiler (e.g. to expand namespace macros of included headers) - it gets the
    # include paths, defines and headers of the dependencies, otherwise includes are not found in a sandbox
    compilation_context = cc_common.merge_compilation_contexts(
        compilation_contexts = [dep[CcInfo].compilation_context for dep in ctx.attr.deps if CcInfo in dep],
    )
    args = ctx.actions.args()
    args.add(ctx.file.hdr)
    args.add("-o", ctx.outputs.out)
    if ctx.attr.include:
        args.add("-f" + ctx.attr.include)
    args.add("-I" + (ctx.label.workspace_root or "."))
    args.add_all(compilation_context.quote_includes, format_each = "-I%s")
    args.add_all(compilation_context.includes, format_each = "-I%s")
    args.add_all(compilation_context.system_includes, format_each = "-I%s")
    args.add_all(compilation_context.framework_includes, format_each = "-F%s")
    args.add_all(compilation_context.defines, format_each = "-D%s")
    args.add_all(ctx.attr.defines, format_each = "-D%s")
    args.add_all(ctx.attr.mocopts)

    # moc reads one argument per line from @file - keeps the command line short on Windows
    args.use_param_file("@%s", use_always = True)
    args.set_param_file_format("multiline")

    ctx.actions.run(
        inputs = depset(ctx.files.hdrs + [ctx.file.hdr], transitive = [compilation_context.headers]),
        outputs = [ctx.outputs.out],
        arguments = [args],
        executable = executable,
        tools = tools,
        execution_requirements = _execution_requirements(ctx),
        mnemonic = "QtMoc",
        progress_message = "Generating %{output}",
    )
    return [DefaultInfo(files = depset([ctx.outputs.out]))]

gen_moc = rule(
    implementation = _gen_moc,
    doc = "Runs the Qt Meta-Object Compiler (moc) on a header, or on a source file that includes the output.",
    attrs = {
        "defines": attr.string_list(doc = "Defines of the library (`defines` and `local_defines`)."),
        "deps": attr.label_list(doc = "Dependencies of the library - their include paths, defines and headers are passed to moc."),
        "hdr": attr.label(allow_single_file = True, mandatory = True, doc = "Header or source file with Q_OBJECT classes."),
        "hdrs": attr.label_list(allow_files = True, doc = "Further headers of the library that `hdr` may include."),
        "include": attr.string(doc = "Path of the header in the `#include` of the generated file (none for a source file)."),
        "mocopts": attr.string_list(doc = "Further arguments to moc, e.g. include paths of the library's `copts`."),
        "out": attr.output(mandatory = True, doc = "Generated C++ file."),
    },
    toolchains = [_TOOLCHAIN_TYPE],
)

def _gencpp(ctx):
    resource_files = [(f, ctx.actions.declare_file(f.path)) for f in ctx.files.files]
    for target_file, output in resource_files:
        ctx.actions.symlink(
            output = output,
            target_file = target_file,
        )

    executable, tools = _qt_tool(ctx, "rcc")
    ctx.actions.run(
        inputs = [resource for _, resource in resource_files] + [ctx.file.qrc],
        outputs = [ctx.outputs.cpp],
        arguments = ["--name", ctx.attr.resource_name, "--output", ctx.outputs.cpp.path, ctx.file.qrc.path],
        executable = executable,
        tools = tools,
        execution_requirements = _execution_requirements(ctx),
        mnemonic = "QtRcc",
        progress_message = "Generating %{output}",
    )
    return [OutputGroupInfo(cpp = depset([ctx.outputs.cpp]))]

gencpp = rule(
    implementation = _gencpp,
    attrs = {
        "resource_name": attr.string(),
        "files": attr.label_list(allow_files = True, mandatory = False),
        "qrc": attr.label(allow_single_file = True, mandatory = True),
        "cpp": attr.output(),
    },
    toolchains = [_TOOLCHAIN_TYPE],
)

def _gencpp2(ctx):
    executable, tools = _qt_tool(ctx, "rcc")
    ctx.actions.run(
        inputs = ctx.files.files + [ctx.file.qrc],
        outputs = [ctx.outputs.cpp],
        arguments = ["--name", ctx.attr.resource_name, "--output", ctx.outputs.cpp.path, ctx.file.qrc.path],
        executable = executable,
        tools = tools,
        execution_requirements = _execution_requirements(ctx),
        mnemonic = "QtRcc",
        progress_message = "Generating %{output}",
    )
    return [OutputGroupInfo(cpp = depset([ctx.outputs.cpp]))]

gencpp2 = rule(
    implementation = _gencpp2,
    attrs = {
        "resource_name": attr.string(),
        "files": attr.label_list(allow_files = True, mandatory = False),
        "qrc": attr.label(allow_single_file = True, mandatory = True),
        "cpp": attr.output(),
    },
    toolchains = [_TOOLCHAIN_TYPE],
)

# generate a qrc file that lists each of the input files.
def _genqrc(ctx):
    content = "<RCC>\n  <qresource prefix=\"/\">"
    for f in ctx.files.files:
        content += "\n    <file>%s</file>" % f.path
    content += "\n  </qresource>\n</RCC>\n"
    ctx.actions.write(output = ctx.outputs.qrc, content = content)
    return [OutputGroupInfo(qrc = depset([ctx.outputs.qrc]))]

genqrc = rule(
    implementation = _genqrc,
    attrs = {
        "files": attr.label_list(allow_files = True, mandatory = True),
        "qrc": attr.output(),
    },
)

def qt_resource_via_qrc(name, qrc_file, files, resource_name = None, target_compatible_with = [], **kwargs):
    """Creates a cc_library containing the contents of all input files using qt's `rcc` tool.

    Args:
      name: rule name
      qrc_file: qt qrc file
      files: a list of files to be included in the resource bundle
      resource_name: The name in `Q_INIT_RESOURCE(name)` (by default made from the package and `name`).
      target_compatible_with: A list of constraint_values that must be satisfied by the target
        platform in order for this toolchain to be selected for a target building for that platform.
      **kwargs: extra args to pass to the cc_library
    """

    # every resource cc_library that is linked into the same binary needs a
    # unique 'name'.
    rsrc_name = resource_name or native.package_name().replace("/", "_") + "_" + name

    outfile = name + "_gen.cpp"
    gencpp2(
        name = name + "_gen",
        resource_name = rsrc_name,
        files = files,
        qrc = qrc_file,
        cpp = outfile,
        target_compatible_with = target_compatible_with,
        tags = kwargs.get("tags"),
    )
    cc_library(
        name = name,
        srcs = [outfile],
        alwayslink = 1,
        target_compatible_with = target_compatible_with,
        **kwargs
    )

def qt_resource(name, files, target_compatible_with = [], **kwargs):
    """Creates a cc_library containing the contents of all input files using qt's `rcc` tool.

    Args:
      name: rule name
      files: a list of files to be included in the resource bundle
      target_compatible_with: A list of constraint_values that must be satisfied by the target
        platform in order for this toolchain to be selected for a target building for that platform.
      **kwargs: extra args to pass to the cc_library
    """
    qrc_file = name + "_qrc.qrc"
    genqrc(name = name + "_qrc", files = files, qrc = qrc_file, target_compatible_with = target_compatible_with)

    # every resource cc_library that is linked into the same binary needs a
    # unique 'name'.
    rsrc_name = native.package_name().replace("/", "_") + "_" + name

    outfile = name + "_gen.cpp"
    gencpp(
        name = name + "_gen",
        resource_name = rsrc_name,
        files = files,
        qrc = qrc_file,
        cpp = outfile,
        target_compatible_with = target_compatible_with,
        tags = kwargs.get("tags"),
    )
    cc_library(
        name = name,
        srcs = [outfile],
        alwayslink = 1,
        target_compatible_with = target_compatible_with,
        **kwargs
    )

def _moc_sources(name, srcs, hdrs, deps, defines, mocopts, target_compatible_with, kwargs):
    """Runs moc on the source files that include their own moc output (`#include "name.moc"`).

    Returns:
      A library with the outputs, found by their base names.
    """
    mocs = []
    dirs = {}
    for src in srcs:
        base = src.rsplit(".", 1)[0]
        gen_moc(
            name = "%s_moc_%s" % (name, base),
            hdr = src,
            hdrs = hdrs,
            deps = deps,
            defines = defines,
            mocopts = mocopts,
            out = base + ".moc",
            target_compatible_with = target_compatible_with,
            tags = kwargs.get("tags"),
            testonly = kwargs.get("testonly"),
        )
        mocs.append(":%s_moc_%s" % (name, base))
        dirs[src.rpartition("/")[0] or "."] = None
    cc_library(
        name = name + "_mocs",
        textual_hdrs = mocs,
        includes = dirs.keys(),
        target_compatible_with = target_compatible_with,
        tags = kwargs.get("tags"),
        testonly = kwargs.get("testonly"),
    )
    return ":%s_mocs" % name

def qt_cc_library(name, srcs, hdrs, normal_hdrs = [], deps = None, copts = [], mocopts = [], moc_srcs = [], moc_data = [], target_compatible_with = [], **kwargs):
    """Compiles a QT library and generates the MOC for it.

    Args:
      name: A name for the rule.
      srcs: The cpp files to compile.
      hdrs: The header files that the MOC compiles to src.
      normal_hdrs: Headers which are not sources for generated code.
      deps: cc_library dependencies for the library.
      copts: cc_library copts
      mocopts: Further arguments to moc, e.g. the include paths of `copts`.
      moc_srcs: Source files with `#include "foo.moc"` for their own moc output.
      moc_data: Further files that moc reads, e.g. the JSON files of Q_PLUGIN_METADATA.
      target_compatible_with: A list of constraint_values that must be satisfied by the target
        platform in order for this toolchain to be selected for a target building for that platform.
      **kwargs: Any additional arguments are passed to the cc_library rule.
    """
    defines = kwargs.get("defines", []) + kwargs.get("local_defines", [])
    if moc_srcs:
        deps = (deps or []) + [_moc_sources(name, moc_srcs, hdrs + normal_hdrs + moc_data, deps or [], defines, mocopts, target_compatible_with, kwargs)]
    _moc_srcs = []
    for hdr in hdrs:
        header_path = "%s/%s" % (native.package_name(), hdr) if len(native.package_name()) > 0 else hdr
        moc_name = "moc_%s" % hdr.rsplit(".", 1)[0]
        gen_moc(
            name = moc_name,
            hdr = hdr,
            hdrs = hdrs + normal_hdrs + moc_data,
            deps = deps or [],
            defines = defines,
            include = header_path,
            mocopts = mocopts,
            out = moc_name + ".cpp",
            target_compatible_with = target_compatible_with,
            tags = kwargs.get("tags"),
            testonly = kwargs.get("testonly"),
        )
        _moc_srcs.append(":" + moc_name)
    cc_library(
        name = name,
        srcs = srcs + _moc_srcs,
        hdrs = hdrs + normal_hdrs,
        textual_hdrs = _moc_srcs,
        deps = deps,
        copts = _copts(copts),
        target_compatible_with = target_compatible_with,
        **kwargs
    )

# Labels are resolved relative to rules_qt - users only need `use_repo` for repositories they reference directly
_LINUX_AARCH64 = Label("//:linux_aarch64")
_LINUX_X86_64 = Label("//:linux_x86_64")
_OSX_ARM64 = Label("//:osx_arm64")
_OSX_X86_64 = Label("//:osx_x86_64")
_WINDOWS = Label("@platforms//os:windows")

def _plugin_data(repository, targets = ["qml", "plugins", "lib", "modules_files", "metatypes_files"]):
    return [Label("{}//:{}".format(repository, target)) for target in targets]

qt_plugin_data = select({
    _LINUX_AARCH64: _plugin_data("@qt_linux_aarch64"),
    _LINUX_X86_64: _plugin_data("@qt_linux_x86_64"),
    _OSX_ARM64: _plugin_data("@qt_mac_aarch64"),
    _OSX_X86_64: _plugin_data("@qt_mac_x86_64"),
    _WINDOWS: _plugin_data("@qt_windows_x86_64", ["plugins", "qml", "plugin_files", "qml_files"]),
})

def update_dict(source, env):
    result = {}
    result.update(source)
    result.update(env)
    return result

def _env_data(repository):
    plugins = Label(repository + "//:plugins")
    return {
        "QT_QPA_PLATFORM_PLUGIN_PATH": "$(location {})/platforms".format(plugins),
        "QML2_IMPORT_PATH": "$(location {})".format(Label(repository + "//:qml")),
        "QT_PLUGIN_PATH": "$(location {})".format(plugins),
    }

LINUX_AARCH64_ENV_DATA = update_dict({"QT_QPA_PLATFORM": "xcb"}, _env_data("@qt_linux_aarch64"))

LINUX_X86_64_ENV_DATA = update_dict({"QT_QPA_PLATFORM": "xcb"}, _env_data("@qt_linux_x86_64"))

# Deprecated - use LINUX_X86_64_ENV_DATA
LINUX_ENV_DATA = LINUX_X86_64_ENV_DATA

MAC_M1_ENV_DATA = _env_data("@qt_mac_aarch64")

MAC_X64_ENV_DATA = _env_data("@qt_mac_x86_64")

WINDOWS_ENV_DATA = _env_data("@qt_windows_x86_64")

def _qt_env(env):
    return select({
        _LINUX_AARCH64: update_dict(LINUX_AARCH64_ENV_DATA, env),
        _LINUX_X86_64: update_dict(LINUX_X86_64_ENV_DATA, env),
        _OSX_ARM64: update_dict(MAC_M1_ENV_DATA, env),
        _OSX_X86_64: update_dict(MAC_X64_ENV_DATA, env),
        _WINDOWS: update_dict(WINDOWS_ENV_DATA, env),
    })

# Qt DLLs needed at runtime on Windows, e.g. by Qt plugins (Linux and macOS use the `lib` directory of `qt_plugin_data`)
_QT_RUNTIME = select({
    _WINDOWS: [Label("@qt_windows_x86_64//:qt_runtime")],
    "//conditions:default": [],
})

def _copts(copts):
    return copts + select({
        _WINDOWS: [],
        "//conditions:default": ["-fPIC"],
    })

def qt_cc_binary(name, srcs, deps = None, copts = [], data = [], env = {}, **kwargs):
    """ cc_binary which depend on qt_cc_library or want to use qt tools

    Args:
      name: A name for the rule.
      srcs: The cpp files to compile.
      deps: cc_library dependencies for the library.
      copts: cc_library copts
      data: which data need to depend
      env: environment value
      **kwargs: Any additional arguments are passed to the cc_library rule.
    """
    if QT_FROM_SOURCE:
        qt_src_cc_binary(name = name, srcs = srcs, deps = deps or [], copts = _copts(copts), data = data, env = env, **kwargs)
        return
    cc_binary(
        name = name,
        srcs = srcs,
        deps = (deps or []) + _QT_RUNTIME,
        copts = _copts(copts),
        data = qt_plugin_data + data,
        env = _qt_env(env),
        **kwargs
    )

def qt_cc_test(name, srcs, deps = None, copts = [], data = [], env = {}, mocopts = [], moc_srcs = [], **kwargs):
    """ cc_test which depend on qt_cc_library or want to use qt tools

    Args:
      name: A name for the rule.
      srcs: The cpp files to compile.
      deps: cc_library dependencies for the library.
      copts: cc_test copts
      data: which data need to depend
      env: environment value
      mocopts: Further arguments to moc, e.g. the include paths of `copts`.
      moc_srcs: Source files with `#include "foo_test.moc"` for their own moc output.
      **kwargs: Any additional arguments are passed to the cc_test rule.
    """
    deps = deps or []
    if moc_srcs:
        moc_kwargs = {"tags": kwargs.get("tags"), "testonly": True}
        deps = deps + [_moc_sources(name, moc_srcs, [], deps, kwargs.get("local_defines", []), mocopts, kwargs.get("target_compatible_with", []), moc_kwargs)]
    if QT_FROM_SOURCE:
        qt_src_cc_test(name = name, srcs = srcs, deps = deps, copts = _copts(copts), data = data, env = env, **kwargs)
        return
    cc_test(
        name = name,
        srcs = srcs,
        deps = deps + _QT_RUNTIME,
        copts = _copts(copts),
        data = qt_plugin_data + data,
        env = _qt_env(env),
        **kwargs
    )

def _qt_repc_impl(ctx):
    repc, tools = _qt_tool(ctx, "repc")
    outs = []
    for src in ctx.files.srcs:
        out = ctx.actions.declare_file("rep_%s_%s.h" % (src.basename[:-len(".rep")], ctx.attr.type), sibling = src)
        outs.append(out)
        ctx.actions.run(
            inputs = [src],
            outputs = [out],
            arguments = ["-o", ctx.attr.type, src.path, out.path],
            executable = repc,
            tools = tools,
            execution_requirements = _execution_requirements(ctx),
            mnemonic = "QtRepc",
            progress_message = "Generating %{output}",
        )
    return [DefaultInfo(files = depset(outs))]

qt_repc = rule(
    implementation = _qt_repc_impl,
    doc = "Runs the Qt Remote Objects Compiler (repc): makes `rep_<name>_<type>.h` next to each `<name>.rep`.",
    attrs = {
        "srcs": attr.label_list(allow_files = [".rep"], doc = "The .rep files."),
        "type": attr.string(mandatory = True, values = ["source", "replica", "merged"], doc = "What to generate."),
    },
    toolchains = [_TOOLCHAIN_TYPE],
)

def _moc_arguments(compilation_context, mocopts):
    """moc's arguments for a header of a library with the given dependencies."""
    return (
        ["-I" + path for path in compilation_context.quote_includes.to_list()] +
        ["-I" + path for path in compilation_context.includes.to_list()] +
        ["-I" + path for path in compilation_context.system_includes.to_list()] +
        ["-F" + path for path in compilation_context.framework_includes.to_list()] +
        ["-D" + define for define in compilation_context.defines.to_list()] +
        mocopts
    )

def _moc_metatypes(ctx, moc, tools, name, hdrs, arguments, inputs):
    """Runs moc on `hdrs` for the metatypes of their classes, and collects them in `<name>_metatypes.json`."""
    jsons = []
    for hdr in hdrs:
        moc_cpp = ctx.actions.declare_file("%s_types/moc_%s.cpp" % (name, hdr.basename.rsplit(".", 1)[0]))
        moc_json = ctx.actions.declare_file(moc_cpp.basename + ".json", sibling = moc_cpp)
        jsons.append(moc_json)
        ctx.actions.run(
            inputs = inputs,
            outputs = [moc_cpp, moc_json],
            arguments = arguments + [hdr.path, "--output-json", "-o", moc_cpp.path],
            executable = moc,
            tools = tools,
            execution_requirements = _execution_requirements(ctx),
            mnemonic = "QtMocJson",
            progress_message = "Reading the QML types of %s" % hdr.short_path,
        )
    metatypes = ctx.actions.declare_file(name + "_metatypes.json")
    ctx.actions.run(
        inputs = jsons,
        outputs = [metatypes],
        arguments = ["--collect-json", "-o", metatypes.path] + [json.path for json in jsons],
        executable = moc,
        tools = tools,
        execution_requirements = _execution_requirements(ctx),
        mnemonic = "QtMocCollectJson",
        progress_message = "Generating %{output}",
    )
    return metatypes

def _used_metatypes(qtinfo, compilation_context):
    """The metatypes of the Qt modules that the dependencies use, as `qt_add_qml_module` passes them to qmltyperegistrar.

    With those of all modules, it warns about each class that two unrelated modules have, e.g. Qt Data Visualization
    and Qt Graphs.
    """
    metatypes = qtinfo.metatypes.to_list()
    defines = {define: None for define in compilation_context.defines.to_list()}
    if "QT_CORE_LIB" not in defines:  # The libraries of an own BUILD file (see README.md) may have no such defines
        return metatypes
    return [
        file
        for file in metatypes
        # E.g. qt6core_metatypes.json, or qt6core_relwithdebinfo_metatypes.json
        if not file.basename.startswith("qt6") or qt_lib_define("Qt" + file.basename[len("qt6"):].split("_")[0]) in defines
    ]

def _qt_qml_module_impl(ctx):
    moc, moc_tools = _qt_tool(ctx, "moc")
    rcc, rcc_tools = _qt_tool(ctx, "rcc")
    registrar, registrar_tools = _qt_tool(ctx, "qmltyperegistrar")
    qtinfo = ctx.toolchains[_TOOLCHAIN_TYPE].qtinfo
    name = ctx.attr.name
    uri = ctx.attr.uri

    compilation_context = cc_common.merge_compilation_contexts(
        compilation_contexts = [dep[CcInfo].compilation_context for dep in ctx.attr.deps if CcInfo in dep],
    )
    arguments = _moc_arguments(compilation_context, ctx.attr.mocopts)
    inputs = depset(ctx.files.hdrs + ctx.files.foreign_hdrs + ctx.files.data, transitive = [compilation_context.headers])

    # The type registrar reads the metatypes of the headers' classes.
    metatypes = _moc_metatypes(ctx, moc, moc_tools, name, ctx.files.hdrs, arguments, inputs)
    foreign_types = _used_metatypes(qtinfo, compilation_context)
    if ctx.files.foreign_hdrs:
        foreign_types = foreign_types + [_moc_metatypes(ctx, moc, moc_tools, name + "_foreign", ctx.files.foreign_hdrs, arguments, inputs)]

    # The code that tells the QML engine the C++ types.
    registrations = ctx.actions.declare_file(name + "_qmltyperegistrations.cpp")
    qmltypes = ctx.actions.declare_file(name + ".qmltypes")
    ctx.actions.run(
        inputs = [metatypes] + foreign_types,
        outputs = [registrations, qmltypes],
        arguments = [
            "--generate-qmltypes=" + qmltypes.path,
            "--import-name=" + uri,
            "--major-version=%d" % ctx.attr.major_version,
            "--minor-version=%d" % ctx.attr.minor_version,
            "--foreign-types=" + ",".join([f.path for f in foreign_types]),
            "-o",
            registrations.path,
            metatypes.path,
        ],
        executable = registrar,
        tools = registrar_tools,
        execution_requirements = _execution_requirements(ctx),
        mnemonic = "QtQmlTypeRegistrar",
        progress_message = "Generating the QML type registrations of " + uri,
    )

    # The .qml files and their qmldir, where the QML engine looks for modules in
    # resources. rcc reads paths relative to the .qrc file.
    prefix = "/qt/qml/" + uri.replace(".", "/")
    version = "%d.%d" % (ctx.attr.major_version, ctx.attr.minor_version)
    qmldir = ctx.actions.declare_file(name + "_qmldir/qmldir")
    ctx.actions.write(qmldir, "".join(
        ["module %s\n" % uri, "typeinfo %s\n" % qmltypes.basename, "prefer :%s/\n" % prefix] +
        ["%s %s %s\n" % (qml.basename[:-len(".qml")], version, qml.basename) for qml in ctx.files.srcs],
    ))
    qrc = ctx.actions.declare_file(name + ".qrc")
    up = "../" * len(qrc.dirname.split("/"))
    ctx.actions.write(qrc, "".join(
        ["<RCC><qresource prefix=\"%s\">\n" % prefix] +
        ["<file alias=\"%s\">%s%s</file>\n" % (f.basename, up, f.path) for f in ctx.files.srcs + [qmldir]] +
        ["</qresource></RCC>\n"],
    ))
    rcc_cpp = ctx.actions.declare_file("rcc_%s.cpp" % name)
    ctx.actions.run(
        inputs = [qrc, qmldir] + ctx.files.srcs,
        outputs = [rcc_cpp],
        arguments = [qrc.path, "--name", name, "-o", rcc_cpp.path],
        executable = rcc,
        tools = rcc_tools,
        execution_requirements = _execution_requirements(ctx),
        mnemonic = "QtRcc",
        progress_message = "Generating %{output}",
    )

    # The static plugin that Q_IMPORT_QML_PLUGIN names, as qt_add_qml_module makes it.
    plugin_class = uri.replace(".", "") + "Plugin"
    plugin_h = ctx.actions.declare_file(name + "_plugin.h")
    ctx.actions.write(plugin_h, """#pragma once
#ifndef QT_STATICPLUGIN
#define QT_STATICPLUGIN
#endif
#include <QtQml/qqmlextensionplugin.h>
class %s : public QQmlEngineExtensionPlugin
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QQmlEngineExtensionInterface_iid)
public:
    using QQmlEngineExtensionPlugin::QQmlEngineExtensionPlugin;
};
""" % plugin_class)
    plugin_cpp = ctx.actions.declare_file("moc_%s_plugin.cpp" % name)
    ctx.actions.run(
        inputs = depset([plugin_h], transitive = [compilation_context.headers]),
        outputs = [plugin_cpp],
        arguments = arguments + ["-Muri=" + uri, "-f" + plugin_h.basename, plugin_h.path, "-o", plugin_cpp.path],
        executable = moc,
        tools = moc_tools,
        execution_requirements = _execution_requirements(ctx),
        mnemonic = "QtMoc",
        progress_message = "Generating the QML plugin of " + uri,
    )

    return [
        DefaultInfo(files = depset([registrations, rcc_cpp, plugin_h, plugin_cpp])),
        OutputGroupInfo(qmltypes = depset([qmltypes, qmldir])),
    ]

qt_qml_module = rule(
    implementation = _qt_qml_module_impl,
    doc = """Generates the sources of a QML module like `qt_add_qml_module`: the C++ types' registrations, the .qml
files in resources and the static plugin. Compile the outputs into a cc_library with `alwayslink = True`.""",
    attrs = {
        "data": attr.label_list(allow_files = True, doc = "Further headers that the headers include."),
        "deps": attr.label_list(doc = "Dependencies of the library - their include paths, defines and headers are passed to moc."),
        "foreign_hdrs": attr.label_list(allow_files = [".h"], doc = "Headers of other libraries' types that QML_FOREIGN names."),
        "hdrs": attr.label_list(allow_files = [".h"], doc = "Headers of the module's C++ types (QML_ELEMENT and the like)."),
        "major_version": attr.int(default = 1, doc = "Major version of the module."),
        "minor_version": attr.int(default = 0, doc = "Minor version of the module."),
        "mocopts": attr.string_list(doc = "Further arguments to moc, e.g. include paths of the library's `copts`."),
        "srcs": attr.label_list(allow_files = [".qml"], doc = "The .qml files of the module."),
        "uri": attr.string(mandatory = True, doc = "The module's import name, e.g. `com.example.app`."),
    },
    toolchains = [_TOOLCHAIN_TYPE],
)

def _qt_translations_impl(ctx):
    lconvert, tools = _qt_tool(ctx, "lconvert")
    outs = []
    for src in ctx.files.srcs:
        qm = ctx.actions.declare_file(src.basename[:-len(".ts")] + ".qm", sibling = src)
        outs.append(qm)
        ctx.actions.run(
            inputs = [src],
            outputs = [qm],
            arguments = [src.path, "-of", "qm", "-o", qm.path],
            executable = lconvert,
            tools = tools,
            execution_requirements = _execution_requirements(ctx),
            mnemonic = "QtLconvert",
            progress_message = "Generating %{output}",
        )
    return [DefaultInfo(files = depset(outs))]

qt_translations = rule(
    implementation = _qt_translations_impl,
    doc = "Compiles translations: makes `<name>.qm` next to each `<name>.ts`, e.g. for `qt_resource_via_qrc`.",
    attrs = {
        "srcs": attr.label_list(allow_files = [".ts"], doc = "The .ts files."),
    },
    toolchains = [_TOOLCHAIN_TYPE],
)
