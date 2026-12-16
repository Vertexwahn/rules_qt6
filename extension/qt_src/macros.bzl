"""Lets the rules_qt macros (qt.bzl) use Qt built from source once a module calls `qt.compile`.

Binaries and tests are then built by the macros of the `@qt` helper repository, which link
Qt's shared libraries and the plugins (QPA, image formats, TLS, ...) that the Qt libraries in
`deps` need. `@rules_qt//:qt_<name>` deps are replaced by the matching library built from
source, so that those macros recognize them.
"""

load("@qt_src_config//:defs.bzl", "QT_SRC")

# Whether a module calls `qt.compile` (decided when the extension runs, not by a flag: Qt
# built from source and prebuilt Qt use different C++ toolchains, so they cannot be mixed)
QT_FROM_SOURCE = QT_SRC != None

_RULES_QT = Label("//:BUILD.bazel")

def _source_dep(dep):
    """`@rules_qt//:qt_<name>` -> the library built from source; other deps are unchanged."""
    if type(dep) == "Label":
        label = dep
    elif type(dep) == type("") and dep.startswith("@"):
        label = native.package_relative_label(dep)
    else:
        return dep
    if label.repo_name != _RULES_QT.repo_name or label.package != "" or not label.name.startswith("qt_"):
        return dep
    return QT_SRC.libraries.get(label.name[len("qt_"):], dep)

def _source_deps(deps):
    if type(deps) != type([]):
        return deps
    return [_source_dep(dep) for dep in deps]

def qt_src_cc_binary(name, deps = [], **kwargs):
    """`qt_cc_binary` with Qt built from source (rules_qt runs moc itself, so the helper does not)."""
    QT_SRC.cc_binary(name = name, deps = _source_deps(deps), moc_hdrs = [], moc_srcs = [], **kwargs)

def qt_src_cc_test(name, deps = [], **kwargs):
    """`qt_cc_test` with Qt built from source (rules_qt runs moc itself, so the helper does not)."""
    QT_SRC.cc_test(name = name, deps = _source_deps(deps), moc_hdrs = [], moc_srcs = [], **kwargs)
