"""Rules for running the shiboken6 binding generator under Bazel.

The generator parses C++ headers with libclang. To parse them exactly as the
C++ toolchain compiles them, and never against the host's /usr/include, it
is driven entirely by the target C++ toolchain:

  * The toolchain's standard include directories (libc++, glibc, kernel and
    clang built-in headers in the hermetic @llvm toolchain) are read from its
    C++ compile flags (`-isystem DIR`, `-Xclang -internal-isystem -Xclang
    DIR`), in order, and passed as --system-include-paths. Shiboken's own
    compiler query (`<compiler> -E -v`) is not used: it splits paired flags
    such as `-target X` and `-Xclang Y`, so it is run with -nostdinc and
    returns nothing.
  * libclang itself gets -nostdinc and the target, so it cannot add host
    directories of its own.
  * Headers of `deps` are passed with --include-paths (as upstream does for
    Qt). As system headers, Shiboken would skip their declarations.
"""

load("@rules_cc//cc:action_names.bzl", "ACTION_NAMES")
load("@rules_cc//cc:cc_library.bzl", "cc_library")
load("@rules_cc//cc:cc_shared_library.bzl", "cc_shared_library")
load("@rules_cc//cc:find_cc_toolchain.bzl", "find_cc_toolchain", "use_cc_toolchain")
load("@rules_cc//cc/common:cc_common.bzl", "cc_common")
load("@rules_cc//cc/common:cc_info.bzl", "CcInfo")

def _target_triple(flags):
    """Returns the target triple from `--target=` or `-target`, if any."""
    for i, f in enumerate(flags):
        if f.startswith("--target="):
            return f[len("--target="):]
        if f == "-target" and i + 1 < len(flags):
            return flags[i + 1]
    return None

def _toolchain_clang_options(flags):
    """Returns target flags from the C++ toolchain for libclang."""
    opts = []
    triple = _target_triple(flags)
    if triple:
        opts.append("--target=" + triple)
    for f in flags:
        if f.startswith("-mmacosx-version-min=") or f.startswith("-mtargetos="):
            opts.append(f)
    return opts

def _toolchain_sysroot(flags):
    """Returns the toolchain's sysroot path from `-isysroot` or `--sysroot=`, if any."""
    for i, f in enumerate(flags):
        if f == "-isysroot" and i + 1 < len(flags):
            return flags[i + 1]
        if f.startswith("--sysroot="):
            return f[len("--sysroot="):]
    return None

def _toolchain_include_dirs(flags):
    """Returns the toolchain's standard include directories, in search order."""
    dirs = []
    n = len(flags)
    for i in range(n):
        f = flags[i]
        if f in ("-isystem", "-cxx-isystem", "-stdlib++-isystem", "-idirafter") and i + 1 < n:
            dirs.append(flags[i + 1])
        elif f.startswith("-stdlib++-isystem") and len(f) > len("-stdlib++-isystem"):
            dirs.append(f[len("-stdlib++-isystem"):])
        elif f.startswith("-isystem") and len(f) > len("-isystem"):
            dirs.append(f[len("-isystem"):])
        elif (f == "-Xclang" and i + 3 < n and
              flags[i + 1] in ("-internal-isystem", "-internal-externc-isystem") and
              flags[i + 2] == "-Xclang"):
            dirs.append(flags[i + 3])
        elif f.startswith("-resource-dir="):
            dirs.append(f[len("-resource-dir="):] + "/include")
    sysroot = _toolchain_sysroot(flags)
    if sysroot:
        dirs.append(sysroot + "/usr/include")
    return dirs

def _toolchain_framework_dirs(flags):
    """Returns framework search directories from the toolchain (macOS SDK)."""
    dirs = []
    n = len(flags)
    for i in range(n):
        f = flags[i]
        if f in ("-iframework", "-F") and i + 1 < n:
            dirs.append(flags[i + 1])
        elif f.startswith("-F") and len(f) > 2:
            dirs.append(f[2:])
    sysroot = _toolchain_sysroot(flags)
    if sysroot and ("apple" in (_target_triple(flags) or "") or "darwin" in (_target_triple(flags) or "")):
        dirs.append(sysroot + "/System/Library/Frameworks")
    return dirs

def _shiboken_generate_impl(ctx):
    cc_toolchain = find_cc_toolchain(ctx)
    feature_configuration = cc_common.configure_features(
        ctx = ctx,
        cc_toolchain = cc_toolchain,
        requested_features = ctx.features,
        unsupported_features = ctx.disabled_features,
    )
    compiler = cc_common.get_tool_for_action(
        feature_configuration = feature_configuration,
        action_name = ACTION_NAMES.cpp_compile,
    )
    toolchain_flags = cc_common.get_memory_inefficient_command_line(
        feature_configuration = feature_configuration,
        action_name = ACTION_NAMES.cpp_compile,
        variables = cc_common.create_compile_variables(
            feature_configuration = feature_configuration,
            cc_toolchain = cc_toolchain,
            user_compile_flags = ctx.fragments.cpp.cxxopts + ctx.fragments.cpp.copts,
        ),
    )

    compilation_contexts = [d[CcInfo].compilation_context for d in ctx.attr.deps]
    include_dirs = []
    defines = []
    headers = []
    for cc in compilation_contexts:
        include_dirs += cc.quote_includes.to_list()
        include_dirs += cc.includes.to_list()
        include_dirs += cc.system_includes.to_list()
        defines += cc.defines.to_list()
        headers.append(cc.headers)

    # The global header and typesystem may include files next to them.
    include_dirs.append(ctx.file.global_header.dirname)
    typesystem_dirs = [f.dirname for f in ctx.files.typesystem_roots] + [
        ctx.file.typesystem.dirname,
    ] + [
        f.dirname
        for f in ctx.files.typesystem_deps
        if f.extension == "xml"
    ]

    out = ctx.actions.declare_directory(ctx.label.name)
    logs = ctx.actions.declare_directory(ctx.label.name + "_logs")

    path_sep = ctx.configuration.host_path_separator
    args = ctx.actions.args()
    args.add("--generator-set=shiboken")
    args.add("--output-directory=" + out.path)
    args.add("--language-level=" + ctx.attr.language_level)
    args.add_joined(depset(include_dirs), join_with = path_sep, format_joined = "--include-paths=%s")
    args.add_joined(depset(typesystem_dirs), join_with = path_sep, format_joined = "--typesystem-paths=%s")
    args.add_joined(
        _toolchain_include_dirs(toolchain_flags),
        join_with = path_sep,
        format_joined = "--system-include-paths=%s",
    )
    framework_dirs = _toolchain_framework_dirs(toolchain_flags)
    if framework_dirs:
        args.add_joined(
            depset(framework_dirs),
            join_with = path_sep,
            format_joined = "--framework-include-paths=%s",
        )
    triple = _target_triple(toolchain_flags) or ""
    if "apple" in triple or "darwin" in triple:
        args.add("--platform=darwin")
    elif "windows" in triple or "mingw" in triple:
        args.add("--platform=windows")
    args.add("--compiler=clang")
    args.add("--compiler-path=" + compiler)
    args.add("--compiler-argument=-nostdinc")
    args.add("--clang-option=-nostdinc")
    args.add_all(_toolchain_clang_options(toolchain_flags), format_each = "--clang-option=%s")
    args.add_all(depset(defines), format_each = "--clang-option=-D%s")
    args.add_all(ctx.attr.defines, format_each = "--clang-option=-D%s")
    if ctx.file.license_file:
        args.add("--license-file=" + ctx.file.license_file.path)
    args.add_all(ctx.attr.flags)
    args.add(ctx.file.global_header)
    args.add(ctx.file.typesystem)

    # The generator also writes its logs (mjb_*.log: rejected classes,
    # functions, ...) into the output directory. They are moved to a
    # separate `logs` output group, with the random name of the temporary
    # file libclang parses normalised, so the sources stay deterministic.
    ctx.actions.run_shell(
        command = """
set -eu
gen="$1"; out="$2"; logs="$3"; shift 3
"$gen" "$@"
for f in "$out"/mjb_*.log; do
  [ -e "$f" ] || continue
  sed -E 's#/[^ ]*/global_[A-Za-z0-9]+\\.hpp#<global header>#g' "$f" > "$logs/$(basename "$f")"
  rm "$f"
done
""",
        arguments = [ctx.executable._generator.path, out.path, logs.path, args],
        tools = [ctx.executable._generator],
        inputs = depset(
            [ctx.file.global_header, ctx.file.typesystem] +
            ctx.files.typesystem_roots + ctx.files.typesystem_deps +
            ([ctx.file.license_file] if ctx.file.license_file else []),
            transitive = headers + [cc_toolchain.all_files],
        ),
        outputs = [out, logs],
        # QHash is seeded randomly per process unless QT_HASH_SEED is set,
        # which made the order of generated registrations vary between runs.
        env = {"QT_HASH_SEED": "0"},
        mnemonic = "ShibokenGenerate",
        progress_message = "Generating %s bindings with shiboken6" % ctx.label.name,
    )
    return [
        DefaultInfo(files = depset([out])),
        OutputGroupInfo(logs = depset([logs])),
    ]

shiboken_generate = rule(
    implementation = _shiboken_generate_impl,
    doc = """Runs shiboken6 on a typesystem and writes the generated sources to a directory.

The output is a tree artifact named after the target, holding the generator's
output (`<package>/<class>_wrapper.cpp`, `<package>_module_wrapper.cpp`,
`<package>_python.h`, ...).""",
    attrs = {
        "defines": attr.string_list(
            doc = "Extra preprocessor defines for parsing (without -D).",
        ),
        "deps": attr.label_list(
            doc = "C++ libraries whose headers the global header includes.",
            providers = [CcInfo],
        ),
        "flags": attr.string_list(
            doc = "Extra generator options, e.g. --enable-parent-ctor-heuristic.",
        ),
        "global_header": attr.label(
            doc = "The header that includes everything to be wrapped.",
            allow_single_file = [".h", ".hpp"],
            mandatory = True,
        ),
        "language_level": attr.string(
            default = "c++17",
            doc = "C++ standard to parse with (shiboken6's default is c++17).",
        ),
        "license_file": attr.label(
            doc = "Licence comment written at the top of every generated file.",
            allow_single_file = True,
        ),
        "typesystem": attr.label(
            doc = "The module's typesystem XML file.",
            allow_single_file = [".xml"],
            mandatory = True,
        ),
        "typesystem_roots": attr.label_list(
            doc = """Files whose directories are searched first for typesystems and
            injected code, for typesystems that refer to them by a relative path
            (e.g. PySide6's `QtCore/typesystem_core_common.xml`).""",
            allow_files = True,
        ),
        "typesystem_deps": attr.label_list(
            doc = "Typesystems it loads and code snippets it injects.",
            allow_files = True,
        ),
        "_generator": attr.label(
            default = Label("//:shiboken6_generator"),
            executable = True,
            cfg = "exec",
        ),
    },
    fragments = ["cpp"],
    toolchains = use_cc_toolchain(),
)

def _py_abi3_import_lib_impl(ctx):
    libs = []
    for li in ctx.attr.dep[CcInfo].linking_context.linker_inputs.to_list():
        for lib in li.libraries:
            if lib.interface_library:
                libs.append(lib.interface_library)
    return [DefaultInfo(files = depset(libs))]

py_abi3_import_lib = rule(
    implementation = _py_abi3_import_lib_impl,
    doc = "Exposes the Windows python3.lib import library from current_py_cc_headers_abi3.",
    attrs = {
        "dep": attr.label(
            default = Label("@rules_python//python/cc:current_py_cc_headers_abi3"),
            providers = [CcInfo],
        ),
    },
)

def shiboken_module(
        name,
        package,
        typesystem,
        global_header,
        typesystem_deps = [],
        typesystem_roots = [],
        flags = [],
        defines = [],
        deps = [],
        header_deps = [],
        link_deps = [],
        dynamic_deps = [],
        srcs = [],
        copts = [],
        license_file = None,
        shared_lib_name = None,
        user_link_flags = [],
        additional_linker_inputs = [],
        **kwargs):
    """Generates a Shiboken binding and links it as a Python extension module.

    Creates:
      * `<name>_generated`: the generator output (`shiboken_generate`).
      * `<name>_headers`: the generated headers, with `includes` pointing at
        the generated package directory. Bindings of dependent modules use it
        (through `header_deps`) to find `<package>_python.h` without linking
        this module's code.
      * `<name>_lib`: a `cc_library` compiling the generated sources and `srcs`
        (extra glue).
      * `<name>`: a `cc_shared_library` named `<name>.abi3.so`, the module
        that Python imports. libshiboken and every library in `dynamic_deps`
        are linked dynamically, never copied in.

    Args:
      name: the Python module name (the `.abi3.so` file name).
      package: the typesystem package, e.g. "minimal" or "PySide6.QtCore".
      typesystem, global_header, typesystem_deps, typesystem_roots, flags,
      defines, license_file: as for `shiboken_generate`.
      deps: C++ libraries the binding wraps (parsed and linked).
      header_deps: headers only, typically other modules' `<name>_headers`.
      link_deps: libraries linked into the module but not parsed (e.g.
        statically registered Qt plugins).
      dynamic_deps: `cc_shared_library` targets providing some of `deps`.
      srcs: extra sources compiled into the module (glue code).
      copts: extra compile options.
      shared_lib_name: the module's file name, `<name>.abi3.so` by default.
        May include a directory (e.g. "PySide6/QtCore.abi3.so") to place the
        module inside a Python package.
      user_link_flags, additional_linker_inputs: as for `cc_shared_library`,
        for linker options that must reach the module's own link (the
        linkopts of a library without objects are dropped).
      **kwargs: common attributes (tags, testonly, visibility, ...).
    """
    visibility = kwargs.pop("visibility", None)
    generated = name + "_generated"
    shiboken_generate(
        name = generated,
        defines = defines,
        deps = deps,
        flags = flags,
        global_header = global_header,
        license_file = license_file,
        typesystem = typesystem,
        typesystem_deps = typesystem_deps,
        typesystem_roots = typesystem_roots,
        visibility = ["//visibility:private"],
        **kwargs
    )
    cc_library(
        name = name + "_headers",
        hdrs = [":" + generated],
        defines = defines,
        includes = [generated + "/" + package.replace(".", "/")],
        deps = deps + header_deps + [Label("//:libshiboken")],
        visibility = visibility,
        **kwargs
    )
    cc_library(
        name = name + "_lib",
        srcs = [":" + generated] + srcs,
        # Upstream builds every binding with -fvisibility=hidden; the module's
        # PyInit_<name> is exported explicitly (LIBSHIBOKEN_EXPORT).
        copts = ["-fvisibility=hidden", "-Wno-deprecated-declarations"] + copts,
        deps = [":" + name + "_headers"] + link_deps,
        alwayslink = True,
        visibility = ["//visibility:private"],
        **kwargs
    )
    if shared_lib_name == None:
        shared_lib_name = select({
            Label("@platforms//os:windows"): name + ".pyd",
            "//conditions:default": name + ".abi3.so",
        })
    py_abi3_lib = Label("//:py_abi3_import_lib")
    platform_link_flags = select({
        Label("@platforms//os:macos"): ["-Wl,-undefined,dynamic_lookup"],
        Label("@platforms//os:windows"): ["$(execpath %s)" % py_abi3_lib],
        "//conditions:default": [],
    })
    platform_linker_inputs = select({
        Label("@platforms//os:windows"): [py_abi3_lib],
        "//conditions:default": [],
    })
    cc_shared_library(
        name = name,
        shared_lib_name = shared_lib_name,
        deps = [":" + name + "_lib"],
        dynamic_deps = [Label("//:libshiboken_shared")] + dynamic_deps,
        user_link_flags = platform_link_flags + user_link_flags,
        additional_linker_inputs = platform_linker_inputs + additional_linker_inputs,
        visibility = visibility,
        **kwargs
    )
