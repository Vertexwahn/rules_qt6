"""Rules of the `qt_src_config` repository: metatypes for the Qt toolchain, unavailable libraries.

Copied into the `qt_src_config` repository by rules_qt (it loads from the sibling `@qt`
repository, which rules_qt itself cannot see).
"""

load("@qt//:qt_tools.bzl", "QtMetaTypesInfo")

_CollectedMetaTypesInfo = provider(
    doc = "Metatypes JSON files found below a target.",
    fields = {"jsons": "depset of File"},
)

_ATTRS = ["actual", "deps", "implementation_deps", "srcs", "textual_hdrs"]

def _collect_impl(target, ctx):
    direct = []
    if QtMetaTypesInfo in target and target[QtMetaTypesInfo].direct_json:
        direct.append(target[QtMetaTypesInfo].direct_json)
    transitive = []
    for attr in _ATTRS:
        value = getattr(ctx.rule.attr, attr, None)
        if value == None:
            continue
        for dep in (value if type(value) == type([]) else [value]):
            if type(dep) == "Target" and _CollectedMetaTypesInfo in dep:
                transitive.append(dep[_CollectedMetaTypesInfo].jsons)
    return [_CollectedMetaTypesInfo(jsons = depset(direct, transitive = transitive))]

_collect = aspect(
    implementation = _collect_impl,
    attr_aspects = _ATTRS,
)

def _qt_src_metatypes_impl(ctx):
    jsons = depset(transitive = [lib[_CollectedMetaTypesInfo].jsons for lib in ctx.attr.libraries])
    return [DefaultInfo(files = jsons)]

qt_src_metatypes = rule(
    implementation = _qt_src_metatypes_impl,
    doc = "The metatypes JSON files of `libraries` and of the Qt modules they depend on.",
    attrs = {
        "libraries": attr.label_list(aspects = [_collect]),
    },
)

def _qt_src_unavailable_impl(ctx):
    fail(ctx.attr.message)

qt_src_unavailable = rule(
    implementation = _qt_src_unavailable_impl,
    doc = "A rules_qt library that the Qt built from source does not provide: fails with `message`.",
    attrs = {
        "message": attr.string(mandatory = True),
    },
)
