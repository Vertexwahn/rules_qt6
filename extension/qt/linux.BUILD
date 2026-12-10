# BUILD file of the Qt repository for Linux (x86_64) created by the `qt` module extension
load("@rules_cc//cc:cc_library.bzl", "cc_library")
load("@rules_qt//extension/qt:qt_libraries.bzl", "QT_LIBRARIES", "qt_lib_define")

[
    cc_library(
        name = "qt_%s_linux" % name,
        srcs = glob(
            [
                "lib/lib%s.so*" % library_name,
                "lib/libicu*.so*",
            ],
            allow_empty = True,
        ),
        hdrs = glob(
            ["include/%s/**" % include_folder],
            allow_empty = True,
        ),
        data = glob(
            [
                "lib/lib%s.so*" % library_name,
                "lib/libicu*.so*",
            ],
            allow_empty = True,
        ),
        defines = [qt_lib_define(include_folder)],
        includes = [
            "include",
            "include/%s" % include_folder,
        ],
        target_compatible_with = ["@platforms//os:linux"],
        visibility = ["//visibility:public"],
        deps = [":%s_linux" % dependency.lstrip(":") for dependency in dependencies],
    )
    for name, include_folder, library_name, dependencies in QT_LIBRARIES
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
    srcs = glob(["plugins/**/*"]),
    visibility = ["//visibility:public"],
)

filegroup(
    name = "lib_files",
    srcs = glob(
        [
            "lib/**/*.so*",
            "lib/**/libicu*",
        ],
        allow_empty = True,
    ),
    visibility = ["//visibility:public"],
)

filegroup(
    name = "qml_files",
    srcs = glob(["qml/**/*"]),
    visibility = ["//visibility:public"],
)

filegroup(
    name = "modules_files",
    srcs = glob(["modules/**/*"]),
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
    ],
    visibility = ["//visibility:public"],
)
