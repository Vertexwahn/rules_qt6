"""Module extension that builds Qt from source.

Usage in `MODULE.bazel`:

    qt = use_extension("@rules_qt//extension:qt.bzl", "build")
    qt.compile(
        components = ["qtbase", "qtgraphs"],
        version = "6.10.2",
    )

The components a requested component depends on are added automatically. Once a module calls
`qt.compile`, the `@rules_qt//:qt_*` libraries, the rules_qt macros and the Qt toolchain use Qt
built from source instead of the prebuilt Qt of `qt.install`. Qt built from source needs a
hermetic C++ toolchain in the root module (see tests_source/MODULE.bazel).

Building from source supports more Qt versions than `qt.install`: see `SUPPORTED_VERSIONS` in
`//extension/qt_src:versions.bzl`.
"""

load(":components.bzl", "COMPONENTS")
load(":config.bzl", "config_build_file", "config_defs_bzl")
load(":repositories.bzl", "qt_src_config_repository", "qt_src_repository")
load(":versions.bzl", "DELTAS", "SOURCES", "SUPPORTED_VERSIONS")

def _overlay(path):
    return Label("//extension/qt_src:{}/overlay.BUILD.bazel".format(path))

def _closure(components):
    """`components` and all components they depend on, sorted."""
    result = {}
    stack = list(components)

    # Starlark has no while loop: the graph has fewer nodes than this bound
    for _ in range(len(COMPONENTS) * len(COMPONENTS) + 1):
        if not stack:
            break
        component = stack.pop()
        if component in result:
            continue
        result[component] = True
        stack.extend(COMPONENTS[component])
    return sorted(result.keys())

def _module_name(mod):
    return "the root module" if mod.is_root else "module '{}'".format(mod.name)

def _build_impl(mctx):
    version = None
    version_from = None
    requested = []

    # The root module comes first: its version wins, other modules must agree with it
    for mod in mctx.modules:
        for tag in mod.tags.compile:
            if tag.version not in SUPPORTED_VERSIONS:
                fail("qt.compile: Qt {} cannot be built from source by rules_qt ({}). Supported versions: {}".format(
                    tag.version,
                    _module_name(mod),
                    ", ".join(SUPPORTED_VERSIONS),
                ))
            if version == None:
                version = tag.version
                version_from = mod
            elif tag.version != version:
                fail("qt.compile: {} requests Qt {}, but {} requests Qt {}. Only one Qt version can be built.".format(
                    _module_name(mod),
                    tag.version,
                    _module_name(version_from),
                    version,
                ))
            for component in tag.components:
                if component not in COMPONENTS or component not in SOURCES[tag.version]:
                    fail("qt.compile: Qt {} has no component '{}' ({}). Available components: {}".format(
                        tag.version,
                        component,
                        _module_name(mod),
                        ", ".join([c for c in COMPONENTS if c in SOURCES[tag.version]]),
                    ))
                requested.append(component)

    components = []
    if version != None:
        # Exclude pyside6/shiboken6 from the C++ umbrella closure so enabling PySide6
        # does not pull GPL-3.0-only C++ libraries (qtcharts, qtdatavis3d, etc.) into
        # @rules_qt//:qt. Every component repo of `version` is still declared below so
        # @pyside6//* targets resolve on demand.
        components = _closure([c for c in requested if c not in ("pyside6", "shiboken6")])
        hub_components = _closure(requested)
        version_deltas = DELTAS.get(version, {})
        hub_deltas = {
            c: {
                "drop": version_deltas.get(c, {}).get("drop", []),
                "append": version_deltas.get(c, {}).get("append", []),
            }
            for c in hub_components
            if c in version_deltas
        }
        hub_delta_files = [
            Label("//extension/qt_src/deltas:{}/{}/{}".format(version, c, snippet))
            for c in hub_components
            for snippet in version_deltas.get(c, {}).get("append", [])
        ]

        # Hub repository: helper rules (`@qt//:qt.bzl`) plus `@qt//<component>` alias
        # subpackages for every requested component (so consumers only `use_repo(qt, "qt")`).
        qt_src_repository(
            name = "qt",
            deltas = json.encode(version_deltas.get("qt", {})),
            hub_components = hub_components,
            hub_delta_files = hub_delta_files,
            hub_deltas = json.encode(hub_deltas),
            hub_overlays = [_overlay("overlays/" + c) for c in hub_components],
            overlay = _overlay("defs"),
            version = version,
        )

        # Every component of the version is declared (repositories are only fetched when used),
        # so references between components always resolve
        for name, source in SOURCES[version].items():
            qt_src_repository(
                name = name,
                deltas = json.encode(DELTAS.get(version, {}).get(name, {})),
                delta_files = [
                    Label("//extension/qt_src/deltas:{}/{}/{}".format(version, name, snippet))
                    for snippet in DELTAS.get(version, {}).get(name, {}).get("append", [])
                ],
                integrity = source.integrity,
                overlay = _overlay("overlays/" + name),
                patches = [
                    Label("//extension/qt_src:overlays/{}/patches/{}".format(name, patch))
                    for patch in _VERSION_PATCHES.get(version, {}).get(name, _PATCHES.get(name, []))
                ],
                strip_prefix = source.strip_prefix,
                urls = source.urls,
                version = version,
            )

    qt_src_config_repository(
        name = "qt_src_config",
        build_file_content = config_build_file(version, components),
        defs_bzl_content = config_defs_bzl(version, components),
    )

    return mctx.extension_metadata(reproducible = True)

# Component -> patches (in overlays/<component>/patches/) applied to every version
_PATCHES = {
    "qtopcua": ["provider_plugin_ownership.patch"],
    "shiboken6": ["deterministic_output.patch"],
}

# Version -> component -> patches overriding _PATCHES for that version
_VERSION_PATCHES = {
    "6.8.3": {
        "qtdeclarative": ["6.8.3/qsgcurvefillnode_include.patch"],
        "qtgrpc": ["6.8.3/protobuf_30_compat.patch"],
        "qtmultimedia": ["6.8.3/dxgi_qtgui_case.patch"],
        "shiboken6": ["6.8.3/deterministic_output.patch"],
    },
    "6.9.3": {
        "shiboken6": ["6.8.3/deterministic_output.patch"],
    },
    "6.12.1": {
        "qtbase": ["6.12.1/no_screencapturekit.patch"],
        "qtmultimedia": [
            "6.12.1/no_screencapturekit.patch",
            "6.12.1/windows_guid_null.patch",
        ],
        "qtopcua": [
            "provider_plugin_ownership.patch",
            "6.12.1/win_arm64_varargs_ua_string.patch",
        ],
    },
}

_compile = tag_class(
    doc = "Builds Qt from source.",
    attrs = {
        "components": attr.string_list(
            mandatory = True,
            doc = "Qt components to build, e.g. `qtbase`. The components they depend on are added automatically.",
        ),
        "version": attr.string(
            mandatory = True,
            doc = "Qt version. Supported: " + ", ".join(SUPPORTED_VERSIONS),
        ),
    },
)

build = module_extension(
    implementation = _build_impl,
    doc = "Builds Qt from source. Creates the repositories `qt_src_config`, `qt` (helper rules) and one per Qt component.",
    tag_classes = {"compile": _compile},
)
