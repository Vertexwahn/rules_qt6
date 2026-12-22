"""Content of the `qt_src_config` repository: switches rules_qt to Qt built from source.

* `defs.bzl`: `QT_SRC`, None unless a module calls `qt.compile`. rules_qt's BUILD file and
  macros (via macros.bzl) read it when they are loaded.
* `BUILD.bazel`: `qt_<name>` for every rules_qt library, the Qt toolchain built from source
  (registered by rules_qt before the prebuilt ones), and `qt` (all libraries built).
"""

load("//extension/qt:qt_libraries.bzl", "QT_LIBRARIES")
load(":libraries.bzl", "QT_SRC_LIBRARIES", "QT_SRC_PLATFORM_LIBRARIES")

# Tools of the Qt toolchain -> target in a component repository
_TOOLS = {
    "lconvert": ("qttools", "lconvert"),
    "moc": ("qtbase", "moc"),
    "qmltyperegistrar": ("qtdeclarative", "qmltyperegistrar"),
    "rcc": ("qtbase", "rcc"),
    "repc": ("qtremoteobjects", "repc"),
    "uic": ("qtbase", "uic"),
}

def config_defs_bzl(version, components):
    """Content of `@qt_src_config//:defs.bzl`.

    Args:
      version: Qt version built from source, or None if no module calls `qt.compile`.
      components: Qt components built from source (including dependencies), sorted.

    Returns:
      The file content.
    """
    if not version:
        return "\n".join([
            '"""No module calls qt.compile: rules_qt uses prebuilt Qt (written by rules_qt)."""',
            "",
            "QT_SRC = None",
            "",
        ])
    libraries = [
        '        "{}": Label("@{}//:{}"),'.format(name, component, target)
        for name, (component, target) in sorted(QT_SRC_LIBRARIES.items())
        if component in components
    ]
    return "\n".join([
        '"""Qt {} built from source (written by rules_qt)."""'.format(version),
        "",
        'load("@qt//:qt.bzl", _qt_cc_binary = "qt_cc_binary", _qt_cc_test = "qt_cc_test")',
        "",
        "QT_SRC = struct(",
        '    version = "{}",'.format(version),
        "    components = [{}],".format(", ".join(['"{}"'.format(c) for c in components])),
        "    cc_binary = _qt_cc_binary,",
        "    cc_test = _qt_cc_test,",
        "    # rules_qt library name -> library built from source",
        "    libraries = {",
    ] + libraries + [
        "    },",
        ")",
        "",
    ])

def config_build_file(version, components):
    """Content of `@qt_src_config//:BUILD.bazel` (arguments as for `config_defs_bzl`).

    Args:
      version: Qt version built from source, or None if no module calls `qt.compile`.
      components: Qt components built from source (including dependencies), sorted.

    Returns:
      The BUILD file content.
    """
    if not version:
        return "# No module calls qt.compile: rules_qt uses prebuilt Qt (written by rules_qt)\n"

    lines = [
        "# Qt {} built from source (written by rules_qt)".format(version),
        "# Components: {}".format(", ".join(components)),
        "",
        'load("@rules_cc//cc:cc_library.bzl", "cc_library")',
        'load("@rules_qt//tools:qt_toolchain.bzl", "qt_toolchain")',
        'load(":rules.bzl", "qt_src_metatypes", "qt_src_unavailable")',
        "",
        'package(default_visibility = ["//visibility:public"])',
        "",
    ]

    available = []
    for name, _, _, _ in QT_LIBRARIES:
        component, target = QT_SRC_LIBRARIES.get(name, (None, None))
        if component in components:
            available.append(name)
            lines.extend([
                "alias(",
                '    name = "qt_{}",'.format(name),
                '    actual = "@{}//:{}",'.format(component, target),
                ")",
                "",
            ])
        else:
            if component:
                reason = "add '{}' to qt.compile(components = [...])".format(component)
            else:
                reason = "it is not available when building Qt from source"
            lines.extend([
                "qt_src_unavailable(",
                '    name = "qt_{}",'.format(name),
                '    message = "@rules_qt//:qt_{}: {}",'.format(name, reason),
                ")",
                "",
            ])

    lines.extend([
        "# All rules_qt libraries of the components built",
        "cc_library(",
        '    name = "qt",',
        "    deps = [",
    ] + ['        ":qt_{}",'.format(name) for name in available if name not in QT_SRC_PLATFORM_LIBRARIES] + [
        "    ]" + "".join([
            ' + select({{"{}": [":qt_{}"], "//conditions:default": []}})'.format(QT_SRC_PLATFORM_LIBRARIES[name], name)
            for name in available
            if name in QT_SRC_PLATFORM_LIBRARIES
        ]) + ",",
        ")",
        "",
        "# Metatypes of the Qt modules, for qt_qml_module (OS-specific libraries only on their OS,",
        "# so that the toolchain stays compatible with every platform)",
        "qt_src_metatypes(",
        '    name = "metatypes",',
        "    libraries = [",
    ] + ['        ":qt_{}",'.format(name) for name in available if name not in QT_SRC_PLATFORM_LIBRARIES] + [
        "    ]" + "".join([
            ' + select({{"{}": [":qt_{}"], "//conditions:default": []}})'.format(QT_SRC_PLATFORM_LIBRARIES[name], name)
            for name in available
            if name in QT_SRC_PLATFORM_LIBRARIES
        ]) + ",",
        ")",
        "",
        "qt_toolchain(",
        '    name = "qt_src",',
        '    metatypes = [":metatypes"],',
    ] + [
        '    {} = "@{}//:{}",'.format(attr, component, target)
        for attr, (component, target) in _TOOLS.items()
        if component in components
    ] + [
        ")",
        "",
        "toolchain(",
        '    name = "qt_src_toolchain",',
        '    toolchain = ":qt_src",',
        '    toolchain_type = "@rules_qt//tools:toolchain_type",',
        ")",
        "",
    ])
    return "\n".join(lines)
