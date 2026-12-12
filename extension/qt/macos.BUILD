# BUILD file of the Qt repository for macOS (universal binaries: arm64 and x86_64) created by the `qt` module extension
load("@rules_cc//cc:cc_library.bzl", "cc_library")
load("@rules_qt//extension/qt:qt_libraries.bzl", "QT_LIBRARIES", "qt_lib_define")
load(":qt_version.bzl", "QT_VERSION")

# Create a mapping of available frameworks by checking for header files in each framework
# We look for any file in the Headers directory to determine if a framework exists
_all_framework_headers = glob(
    ["lib/*.framework/Headers/*"],
    allow_empty = True,
)

# Extract unique framework names from the header paths
_available_framework_names = {hdr.split("/")[1].replace(".framework", ""): True for hdr in _all_framework_headers}.keys()

# Convert Qt6XXX library names to QtXXX framework names (e.g., Qt6Core -> QtCore, Qt63DCore -> Qt3DCore)
_framework_names = {library_name: ("Qt" + library_name[3:] if library_name.startswith("Qt6") else library_name) for _, _, library_name, _ in QT_LIBRARIES}

# Shared by all frameworks, e.g. so that the rpath is passed only once to the linker
# (ld warns about every duplicate -rpath when a binary links several Qt modules)
cc_library(
    name = "qt_common_mac",
    additional_linker_inputs = [":lib"],
    # qyieldcpu.h of Qt 6.8 calls __yield() on arm64, which recent Apple Clang versions do not declare
    defines = select({
        "@platforms//cpu:aarch64": ["__yield=__builtin_arm_yield"],
        "//conditions:default": [],
    }) if QT_VERSION.startswith("6.8.") else [],
    linkopts = ["-rpath $(rootpath :lib)"],
    target_compatible_with = ["@platforms//os:osx"],
)

[
    cc_library(
        name = "qt_%s_mac" % name,
        hdrs = glob(
            ["lib/%s.framework/Headers/**" % include_folder],
            allow_empty = True,
        ),
        additional_linker_inputs = [":lib"],
        defines = [qt_lib_define(include_folder)],
        include_prefix = "%s" % include_folder,
        includes = [
            "lib/%s.framework/Headers" % include_folder,
        ],
        linkopts = ["-F $(execpath :lib)"] + [
            "-framework %s" % _framework_names[library_name],  # macOS qt libs do not contain a 6 - e.g. instead of Qt6Core the lib is called QtCore
        ],
        strip_include_prefix = "lib/%s.framework/Headers" % include_folder,
        target_compatible_with = ["@platforms//os:osx"],
        visibility = ["//visibility:public"],
        deps = [":qt_common_mac"] + [":%s_mac" % dependency.lstrip(":") for dependency in dependencies],
    )
    for name, include_folder, library_name, dependencies in QT_LIBRARIES
    if _framework_names[library_name] in _available_framework_names
]

# Modules with headers only (e.g. QtQmlIntegration) are not frameworks
[
    cc_library(
        name = "qt_%s_mac" % name,
        hdrs = glob(["include/%s/**" % include_folder]),
        defines = [qt_lib_define(include_folder)],
        includes = [
            "include",
            "include/%s" % include_folder,
        ],
        target_compatible_with = ["@platforms//os:osx"],
        visibility = ["//visibility:public"],
        deps = [":%s_mac" % dependency.lstrip(":") for dependency in dependencies],
    )
    for name, include_folder, library_name, dependencies in QT_LIBRARIES
    if _framework_names[library_name] not in _available_framework_names and glob(
        ["include/%s/*" % include_folder],
        allow_empty = True,
    )
]

# Create stub libraries for Qt modules that don't exist on macOS
# This prevents build failures when code depends on `:qt` which includes all modules
[
    cc_library(
        name = "qt_%s_mac" % name,
        tags = ["manual"],  # Don't build unless explicitly requested
        target_compatible_with = ["@platforms//os:osx"],
        visibility = ["//visibility:public"],
    )
    for name, include_folder, library_name, _ in QT_LIBRARIES
    if _framework_names[library_name] not in _available_framework_names and not glob(
        ["include/%s/*" % include_folder],
        allow_empty = True,
    )
]

cc_library(
    name = "qt_hdrs",
    hdrs = glob(["include/**"]),
    includes = [
        "include",
    ],
    visibility = ["//visibility:public"],
)

filegroup(
    name = "uic",
    srcs = ["libexec/uic"],
    visibility = ["//visibility:public"],
)

filegroup(
    name = "moc",
    srcs = ["libexec/moc"],
    visibility = ["//visibility:public"],
)

filegroup(
    name = "rcc",
    srcs = ["libexec/rcc"],
    visibility = ["//visibility:public"],
)

filegroup(
    name = "lconvert",
    srcs = glob(
        ["bin/lconvert"],
        allow_empty = True,
    ),
    visibility = ["//visibility:public"],
)

filegroup(
    name = "repc",
    srcs = glob(
        ["libexec/repc"],
        allow_empty = True,
    ),
    visibility = ["//visibility:public"],
)

filegroup(
    name = "qmltyperegistrar",
    srcs = glob(
        ["libexec/qmltyperegistrar"],
        allow_empty = True,
    ),
    visibility = ["//visibility:public"],
)

filegroup(
    name = "plugin_files",
    srcs = glob(
        ["plugins/**/*"],
        allow_empty = True,
    ),
    visibility = ["//visibility:public"],
)

filegroup(
    name = "qml_files",
    srcs = glob(
        ["qml/**/*"],
        allow_empty = True,
    ),
    visibility = ["//visibility:public"],
)

filegroup(
    name = "modules_files",
    srcs = glob(
        ["modules/**/*"],
        allow_empty = True,
    ),
    visibility = ["//visibility:public"],
)

filegroup(
    name = "metatypes_files",
    srcs = glob(
        ["metatypes/**/*"],
        allow_empty = True,
    ),
    visibility = ["//visibility:public"],
)

exports_files(
    [
        "qml",
        "plugins",
        "lib",
        "share",
    ],
    visibility = ["//visibility:public"],
)
