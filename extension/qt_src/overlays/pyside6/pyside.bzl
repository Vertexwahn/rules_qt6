"""Macros for building PySide6 modules (sources/pyside6/cmake/Macros/PySideModules.cmake).

Used from the root package of @pyside6, where all upstream sources live; the
Python package itself is assembled under `PySide6/` in the output tree.
"""

load("//:version.bzl", "QT_VERSION")
load("@qt//:qt.bzl", "qt_cc_library", "qt_shared_libs")
load("@rules_cc//cc:cc_library.bzl", "cc_library")
load("@shiboken6//:shiboken.bzl", "shiboken_module")

PYSIDE6 = "sources/pyside6/PySide6"

# Every module: the Qt libraries it wraps, and the PySide modules whose types
# it uses (<Module>_deps upstream, made transitive here). Listed in upstream's
# import order (__init__.py's __pre_all__).
MODULES = {
    "QtCore": struct(qt = ["@qtbase//:core"], deps = []),
    "QtGui": struct(qt = ["@qtbase//:gui"], deps = ["QtCore"]),
    "QtWidgets": struct(qt = ["@qtbase//:widgets"], deps = ["QtGui"]),
    "QtPrintSupport": struct(qt = ["@qtbase//:printsupport"], deps = ["QtWidgets"]),
    "QtSql": struct(qt = ["@qtbase//:sql"], deps = ["QtWidgets"]),
    "QtNetwork": struct(qt = ["@qtbase//:network"], deps = ["QtCore"]),
    "QtTest": struct(qt = ["@qtbase//:test"], deps = ["QtWidgets"]),
    "QtConcurrent": struct(qt = ["@qtbase//:concurrent"], deps = ["QtCore"]),
    "QtDBus": struct(qt = ["@qtbase//:dbus"], deps = ["QtCore"]),
    "QtXml": struct(qt = ["@qtbase//:xml"], deps = ["QtCore"]),
    "QtOpenGL": struct(qt = ["@qtbase//:opengl"], deps = ["QtGui"]),
    "QtOpenGLWidgets": struct(qt = ["@qtbase//:openglwidgets"], deps = ["QtOpenGL", "QtWidgets"]),
    "QtSvg": struct(qt = ["@qtsvg//:svg"], deps = ["QtGui"]),
    "QtQml": struct(qt = ["@qtdeclarative//:qml"], deps = ["QtNetwork"]),
    # check_qt_opengl() adds QtOpenGL to the Quick modules when it is built.
    "QtQuick": struct(qt = ["@qtdeclarative//:quick"], deps = ["QtGui", "QtNetwork", "QtOpenGL", "QtQml"]),
    "QtQuickControls2": struct(qt = ["@qtdeclarative//:quickcontrols2"], deps = ["QtQuick"]),
    "QtQuickWidgets": struct(qt = ["@qtdeclarative//:quickwidgets"], deps = ["QtQuick", "QtWidgets"]),
    "QtQuick3D": struct(qt = ["@qtquick3d//:quick3d"], deps = ["QtQuick"]),
    # Phase 5: add-on modules.
    "QtQuickTest": struct(qt = ["@qtdeclarative//:quicktest"], deps = ["QtQuick"]),
    "QtSvgWidgets": struct(qt = ["@qtsvg//:svgwidgets"], deps = ["QtSvg", "QtWidgets"]),
    "QtUiTools": struct(qt = ["@qttools//:uitools"], deps = ["QtWidgets"]),
    "QtHelp": struct(qt = ["@qttools//:help"], deps = ["QtWidgets"]),
    "QtDesigner": struct(qt = ["@qttools//:designer"], deps = ["QtWidgets"]),
    "QtCharts": struct(qt = ["@qtcharts//:charts"], deps = ["QtGui", "QtWidgets"]),
    "QtDataVisualization": struct(qt = ["@qtdatavis3d//:datavisualization"], deps = ["QtGui"]),
    "QtGraphs": struct(qt = ["@qtgraphs//:graphs"], deps = ["QtNetwork", "QtGui", "QtOpenGL", "QtQml", "QtQuick", "QtQuick3D"]),
    "QtGraphsWidgets": struct(qt = ["@qtgraphs//:graphswidgets"], deps = ["QtQuickWidgets", "QtGraphs"]),
    "Qt3DCore": struct(qt = ["@qt3d//:3dcore"], deps = ["QtGui", "QtNetwork"]),
    "Qt3DRender": struct(qt = ["@qt3d//:3drender"], deps = ["Qt3DCore", "QtOpenGL"]),
    "Qt3DInput": struct(qt = ["@qt3d//:3dinput"], deps = ["Qt3DCore"]),
    "Qt3DLogic": struct(qt = ["@qt3d//:3dlogic"], deps = ["Qt3DCore"]),
    "Qt3DAnimation": struct(qt = ["@qt3d//:3danimation"], deps = ["Qt3DRender"]),
    "Qt3DExtras": struct(qt = ["@qt3d//:3dextras"], deps = ["Qt3DRender"]),
    "QtMultimedia": struct(qt = ["@qtmultimedia//:multimedia"], deps = ["QtGui", "QtNetwork"]),
    "QtMultimediaWidgets": struct(qt = ["@qtmultimedia//:multimediawidgets"], deps = ["QtWidgets", "QtMultimedia"]),
    "QtSpatialAudio": struct(qt = ["@qtmultimedia//:spatialaudio"], deps = ["QtMultimedia"]),
    "QtTextToSpeech": struct(qt = ["@qtspeech//:tts"], deps = ["QtMultimedia"]),
    "QtPositioning": struct(qt = ["@qtpositioning//:positioning"], deps = ["QtCore"]),
    "QtLocation": struct(qt = ["@qtlocation//:location"], deps = ["QtPositioning"]),
    "QtBluetooth": struct(qt = ["@qtconnectivity//:bluetooth"], deps = ["QtCore"]),
    "QtNfc": struct(qt = ["@qtconnectivity//:nfc"], deps = ["QtCore"]),
    "QtSerialPort": struct(qt = ["@qtserialport//:serialport"], deps = ["QtCore"]),
    "QtSerialBus": struct(qt = ["@qtserialbus//:serialbus"], deps = ["QtNetwork", "QtSerialPort"]),
    "QtSensors": struct(qt = ["@qtsensors//:sensors"], deps = ["QtCore"]),
    "QtScxml": struct(qt = ["@qtscxml//:scxml"], deps = ["QtCore"]),
    "QtStateMachine": struct(qt = ["@qtscxml//:statemachine"], deps = ["QtGui"]),
    "QtNetworkAuth": struct(qt = ["@qtnetworkauth//:networkauth"], deps = ["QtNetwork"]),
    "QtRemoteObjects": struct(qt = ["@qtremoteobjects//:remoteobjects"], deps = ["QtNetwork"]),
    "QtWebChannel": struct(qt = ["@qtwebchannel//:webchannel"], deps = ["QtCore"]),
    "QtWebSockets": struct(qt = ["@qtwebsockets//:websockets"], deps = ["QtNetwork"]),
    "QtHttpServer": struct(qt = ["@qthttpserver//:httpserver"], deps = ["QtConcurrent", "QtNetwork", "QtWebSockets"]),
}

# Modules whose Qt libraries or plugins load QtGui although they do not
# depend on PySide6.QtGui (qtlocation links QtQuick, qtnetworkauth links
# QtGui; PySide6.QtQml links the QtQuick plugins). Checked by
# //tests/pyside:runtime_closure_test.
LOADS_GUI_INDIRECTLY = ["QtLocation", "QtNetworkAuth", "QtQml"]

# Modules that are declared but not built, with the reason. Upstream modules
# missing from MODULES altogether need a Qt module this workspace does not
# have: QtPdf, QtPdfWidgets, QtWebEngine*, QtWebView (QtWebEngine on Linux)
# and QtAxContainer (Windows).
NOT_BUILT = {
    # cc_shared_library: @qttools//:designer_shared links designercomponents
    # and the Quick libraries statically while they are also reachable as
    # _shared libraries ("Nodes with linker_inputs linked statically and
    # dynamically"); needs a fix in qt_bazel's qttools.
    "QtDesigner": "qttools designer_shared links its dependencies statically",
}

# The modules built; tests that import anything else are not generated.
BUILT_MODULES = [m for m in MODULES if m not in NOT_BUILT]

# Options upstream passes to every module: GENERATOR_EXTRA_FLAGS in
# sources/pyside6/cmake/PySideSetup.cmake, plus PySideModules.cmake.
GENERATOR_FLAGS = [
    "--enable-parent-ctor-heuristic",
    "--enable-pyside-extensions",
    "--enable-return-value-heuristic",
    "--use-isnull-as-nb-bool",
    "--lean-headers",
    "--api-version=" + QT_VERSION,
]

# Qt plugins linked into QtGui, so that a Python process (which has no C++
# main to link them into) gets the same ones as qt_cc_binary gives a GUI
# binary: offscreen and the image formats everywhere, plus the per-OS
# platform plugins. They register themselves (Q_IMPORT_PLUGIN) when QtGui is
# imported.
GUI_PLUGINS_COMMON = [
    "@qtbase//:offscreen",
    "@qtbase//:qgif",
    "@qtbase//:qico",
    "@qtbase//:qjpeg",
]

# QML modules, linked into PySide6.QtQml so that a QQmlApplicationEngine
# created after `import PySide6.QtQml` finds QtQuick, QtQuick.Controls and
# QtQuick3D without the program importing PySide6.QtQuick*. Platform-specific styles
# (macOS, iOS, Windows, native) are left out.
QML_PLUGINS = ["@qtdeclarative//:" + p for p in [
    # QtQml, QtQml.Models, QtQml.WorkerScript, Qt.labs.*
    "qmlplugin",
    "qtqmlcoreplugin",
    "qmlnetworkplugin",
    "qmlsettingsplugin",
    "qmllocalstorageplugin",
    "qmlxmllistmodelplugin",
    "qmlfolderlistmodelplugin",
    "labsmodelsplugin",
    "labsanimationplugin",
    "labssynchronizerplugin",
    "sharedimageplugin",
    "qmlwavefrontmeshplugin",
    # QtQuick and its add-ons
    "qtquick2plugin",
    "quickwindow",
    "qquicklayoutsplugin",
    "qmlshapesplugin",
    "qtquickshapesdesignhelpersplugin",
    "qquickvectorimageplugin",
    "qquickvectorimagehelpersplugin",
    "particlesplugin",
    "effectsplugin",
    # QtQuick.Controls, its portable styles, and dialogs
    "qtquicktemplates2plugin",
    "qtquickcontrols2plugin",
    "qtquickcontrols2implplugin",
    "qtquickcontrols2basicstyleplugin",
    "qtquickcontrols2basicstyleimplplugin",
    "qtquickcontrols2fusionstyleplugin",
    "qtquickcontrols2fusionstyleimplplugin",
    "qtquickcontrols2materialstyleplugin",
    "qtquickcontrols2materialstyleimplplugin",
    "qtquickcontrols2universalstyleplugin",
    "qtquickcontrols2universalstyleimplplugin",
    "qtquickcontrols2imaginestyleplugin",
    "qtquickcontrols2imaginestyleimplplugin",
    "qtquickcontrols2fluentwinui3styleplugin",
    "qtquickcontrols2fluentwinui3styleimplplugin",
    "qtquickdialogsplugin",
    "qtquickdialogs2quickimplplugin",
    "qtlabsplatformplugin",
]]

# QtQuick3D's QML modules and its asset importer, also linked into
# PySide6.QtQml: they depend statically on the QtQuick plugins, and a static
# plugin must be linked into exactly one shared object (a second copy aborts
# with "Cannot add multiple registrations for QtQuick.Window").
QUICK3D_PLUGINS = ["@qtquick3d//:" + p for p in [
    "qquick3dplugin",
    "qtquick3dassetutilsplugin",
    "qtquick3deffectplugin",
    "qtquick3dhelpersplugin",
    "qtquick3dhelpersimplplugin",
    "qtquick3dparticles3dplugin",
    "qtquick3dparticleeffectsplugin",
    "assimpimporterplugin",
]]

GUI_PLUGINS_LINUX = [
    "@qtbase//:glvnd_stubs",
    "@qtbase//:qwayland",
    "@qtbase//:qwayland_bradient_decoration_plugin",
    "@qtbase//:qwayland_egl_client_buffer_plugin",
    "@qtbase//:qwayland_wl_shell_integration_plugin",
    "@qtbase//:qwayland_xdg_shell_integration_plugin",
    "@qtbase//:qxcb_egl_integration",
    "@qtbase//:qxcb_glx_integration",
    "@qtbase//:xcb",
]

# PYTHONPATH for child interpreters that tests start, relative to a test's
# working directory (the main repository's runfiles root): the repositories
# holding the PySide6 and shiboken6 packages.
TEST_PYTHONPATH = ":".join([
    "../" + Label("//:PySide6").repo_name,
    "../" + Label("@shiboken6//shiboken6").repo_name,
])

def transitive_module_deps(name):
    """Returns the PySide modules `name` depends on, transitively."""
    result = []
    todo = list(MODULES[name].deps)
    for _ in range(len(MODULES)):
        if not todo:
            break
        next_todo = []
        for m in todo:
            if m not in result:
                result.append(m)
                next_todo += MODULES[m].deps
        todo = next_todo
    return result

def _typesystem_name(name):
    # QtCore -> typesystem_core.xml, QtWidgets -> typesystem_widgets.xml.
    return "typesystem_%s.xml" % name[len("Qt"):].lower()

def pyside_module(
        name,
        plugins = [],
        qml_plugins = [],
        link_libs = [],
        glue_srcs = [],
        glue_hdrs = [],
        glue_moc_hdrs = [],
        glue_moc_srcs = [],
        dropped_entries = [],
        **kwargs):
    """Builds one PySide6 module, e.g. `PySide6/QtCore.abi3.so`.

    The wrapped Qt libraries and the PySide module dependencies come from
    MODULES. Creates `<name>_global_h` (the generator's module header),
    `<name>_glue` (the module's hand-written C++ sources, if any), and through
    `shiboken_module`: `<name>_generated`, `<name>_headers` and `<name>` (the
    extension module).

    Args:
      name: the module, e.g. "QtCore".
      plugins: statically registered Qt plugins to link into the module.
      qml_plugins: QML module plugins of an add-on module, linked into it.
        The module then links PySide6.QtQml dynamically, so that the QtQuick
        plugins they depend on stay in PySide6.QtQml alone. QML importing
        them needs the PySide module imported first.
      link_libs: other static libraries linked into the module, unparsed
        (e.g. libpysideremoteobjects).
      glue_srcs, glue_hdrs, glue_moc_hdrs, glue_moc_srcs: the module's static
        sources (<Module>_static_sources upstream), compiled with moc.
      dropped_entries: types to drop (--drop-type-entries), for Qt features
        that are disabled.
      **kwargs: common attributes (tags, visibility, ...).
    """
    module_dir = PYSIDE6 + "/" + name
    lower = name.lower()
    module_deps = transitive_module_deps(name)

    # The Qt libraries of this module and of every module it depends on, as
    # in upstream's CMake. Some Qt headers include those of a dependency
    # (e.g. qsqlrelationaldelegate.h includes QtWidgets).
    # Ordered from QtCore outwards, ending with the module's own library, so
    # that the include path finds QtCore's qabstractanimation.h before
    # Qt3DAnimation's (generated headers include Qt headers by bare name).
    qt_deps = []
    for m in reversed(module_deps):
        qt_deps += [d for d in MODULES[m].qt if d not in qt_deps]
    qt_deps += [d for d in MODULES[name].qt if d not in qt_deps]

    # sources/pyside6/PySide6/CMakeLists.txt: the module header is the
    # optional pre header, the *contents* of pyside6_global.h (an #include
    # would make shiboken emit `#include <pyside6_global.h>` for the types it
    # declares), the Qt module header, then the optional post header. The
    # fragments' only configure variables are @Qt6<Module>_FOUND@.
    pre = native.glob([module_dir + "/%s_global.pre.h.in" % name], allow_empty = True)
    post = native.glob([module_dir + "/%s_global.post.h.in" % name], allow_empty = True)
    parts = ["cat $(location %s);" % p for p in pre]
    parts.append("cat $(location %s/pyside6_global.h);" % PYSIDE6)
    # qt_bazel generates empty <Module>Depends headers outside qtbase, so the
    # dependency modules' headers (which <Module>/<Module> would pull in) are
    # included explicitly, or their classes are missing from the code model.
    for m in reversed(module_deps):
        parts.append("echo '#include <%s/%s>';" % (m, m))
    parts.append("echo '#include <%s/%s>';" % (name, name))
    parts += ["cat $(location %s);" % p for p in post]
    native.genrule(
        name = name + "_global_h",
        srcs = pre + [PYSIDE6 + "/pyside6_global.h"] + post,
        outs = [name + "_global.h"],
        cmd = "{ " + " echo;".join(parts) + " } | sed -e 's/@Qt6[A-Za-z]*_FOUND@/1/' > $@",
        visibility = ["//visibility:private"],
    )

    # The module directory, for `#include "glue/..."` in generated code.
    cc_library(
        name = name + "_includes",
        hdrs = native.glob([module_dir + "/**/*.h"], allow_empty = True),
        includes = [module_dir],
        visibility = ["//visibility:private"],
    )

    common_deps = qt_deps + [
        ":" + name + "_includes",
        ":libpyside",
        ":pyside6_headers",
    ]
    pyside_shared = [":libpyside_shared"]
    if qml_plugins:
        pyside_shared.append(":QtQml")
    plugins = plugins + qml_plugins

    # Whether the module loads QtGui (directly, through its plugins, or
    # through its Qt libraries). Such a module records the glvnd libraries
    # (see below) and links PySide6.QtGui, where the platform plugins are, so
    # that C++ creating a QGuiApplication finds them even if Python never
    # imported PySide6.QtGui (QtQuickTest's QUICK_TEST_MAIN).
    loads_gui = (name == "QtGui" or "QtGui" in module_deps or bool(qml_plugins) or
                 name in LOADS_GUI_INDIRECTLY)
    if loads_gui and name != "QtGui":
        pyside_shared.append(":QtGui")
    if name == "QtQml" or "QtQml" in module_deps:
        common_deps.append(":libpysideqml")
        pyside_shared.append(":libpysideqml_shared")
    glue = []
    if glue_srcs or glue_moc_hdrs:
        # Linked into the module but not parsed by the generator: glue
        # includes the generated headers of the module itself and of its
        # dependencies (pyside6_qtqml_python.h, ...). Its own headers are
        # found through :<name>_includes and :pyside6_headers.
        qt_cc_library(
            name = name + "_glue",
            srcs = glue_srcs,
            hdrs = glue_hdrs,
            copts = ["-fvisibility=hidden"],
            local_defines = ["QT_LEAN_HEADERS=1"],
            moc_hdrs = glue_moc_hdrs,
            moc_srcs = glue_moc_srcs,
            visibility = ["//visibility:private"],
            alwayslink = True,
            deps = common_deps + [":%s_headers" % m for m in [name] + module_deps],
        )
        glue = [":" + name + "_glue"]

    typesystem_deps = native.glob([
        module_dir + "/*.xml",
        module_dir + "/glue/*",
        PYSIDE6 + "/templates/*.xml",
        # Typesystems inject code from other modules' glue as well
        # (QtGraphs uses glue/qtdatavisualization.cpp).
        PYSIDE6 + "/glue/*.cpp",
        PYSIDE6 + "/doc/%s.rst" % lower,
    ], allow_empty = True)
    for m in module_deps:
        typesystem_deps += native.glob([
            PYSIDE6 + "/%s/*.xml" % m,
            PYSIDE6 + "/%s/glue/*" % m,
            PYSIDE6 + "/doc/%s.rst" % m.lower(),
        ], allow_empty = True)

    flags = list(GENERATOR_FLAGS)
    if dropped_entries:
        flags.append("--drop-type-entries=" + ";".join(dropped_entries))

    # Qt is linked only dynamically: every Qt library the module, its glue
    # and its plugins use comes from its `_shared` library, so all modules
    # share one Qt (one QCoreApplication, one metatype registry).
    # libQt6Gui records DT_NEEDED on the system's libEGL.so.1 and libGL.so.1
    # (glvnd). @qtbase//:gui_shared links them as --as-needed stubs, records
    # neither, and relies on lazy binding; Python loads extension modules
    # with RTLD_NOW, so every module that loads QtGui records them instead
    # (including through its plugins: PySide6.QtQml links the Quick ones).
    # The stubs are link-time only: the system libglvnd is used at runtime.
    gl_link_flags = []
    gl_linker_inputs = []
    if loads_gui:
        gl_link_flags = select({
            Label("@platforms//os:linux"): [
                "-L$(execpath %s)" % Label("@libglvnd//:libdir"),
                "-Wl,--push-state,--no-as-needed",
                "-lEGL",
                "-lGL",
                "-Wl,--pop-state",
            ],
            "//conditions:default": [],
        })
        gl_linker_inputs = select({
            Label("@platforms//os:linux"): [Label("@libglvnd//:libdir")],
            "//conditions:default": [],
        })

    shiboken_module(
        name = name,
        package = "PySide6." + name,
        user_link_flags = gl_link_flags,
        additional_linker_inputs = gl_linker_inputs,
        shared_lib_name = "PySide6/%s.abi3.so" % name,
        copts = ["-DQT_LEAN_HEADERS=1"],
        deps = common_deps,
        dynamic_deps = pyside_shared + qt_shared_libs(qt_deps + [
            Label(p)
            for p in plugins + link_libs
        ]),
        flags = flags,
        global_header = ":%s_global.h" % name,
        header_deps = [":%s_headers" % m for m in module_deps],
        license_file = PYSIDE6 + "/licensecomment.txt",
        link_deps = glue + plugins + link_libs,
        typesystem = module_dir + "/" + _typesystem_name(name),
        typesystem_deps = typesystem_deps,
        # Typesystems name each other relative to the PySide6 directory
        # (QtCore/typesystem_core_common.xml, templates/core_common.xml).
        typesystem_roots = [PYSIDE6 + "/licensecomment.txt"],
        **kwargs
    )

def pyside_modules():
    """Declares every module in BUILT_MODULES, with its extras from
    sources/pyside6/PySide6/<Module>/CMakeLists.txt."""
    extras = {
        "QtCore": dict(
            # QtCore_static_sources.
            glue_hdrs = [PYSIDE6 + "/qiopipe.h"],
            glue_moc_hdrs = [PYSIDE6 + "/qiopipe.h"],
            glue_moc_srcs = [PYSIDE6 + "/QtCore/glue/qiopipe.cpp"],
            glue_srcs = [PYSIDE6 + "/QtCore/glue/" + s for s in [
                "core_snippets.cpp",
                "qeasingcurve_glue.cpp",
                "qiopipe.cpp",
                "qtcorehelper.cpp",
            ]],
        ),
        "QtGui": dict(
            # QPYTEXTOBJECT_MOC.
            glue_hdrs = [PYSIDE6 + "/qpytextobject.h"],
            glue_moc_hdrs = [PYSIDE6 + "/qpytextobject.h"],
            plugins = GUI_PLUGINS_COMMON + GUI_PLUGINS_LINUX,
        ),
        "QtQml": dict(
            # QtQml_static_sources.
            glue_hdrs = [
                PYSIDE6 + "/QtQml/pysideqmlvolatilebool.h",
                PYSIDE6 + "/qpyqmlparserstatus.h",
                PYSIDE6 + "/qpyqmlpropertyvaluesource.h",
            ],
            glue_moc_hdrs = [
                PYSIDE6 + "/qpyqmlparserstatus.h",
                PYSIDE6 + "/qpyqmlpropertyvaluesource.h",
            ],
            glue_srcs = [PYSIDE6 + "/QtQml/pysideqmlvolatilebool.cpp"],
            plugins = QML_PLUGINS + QUICK3D_PLUGINS,
        ),
        "QtQuick": dict(
            # QtQuick_registerType.
            glue_hdrs = [PYSIDE6 + "/QtQuick/pysidequickregistertype.h"],
            glue_srcs = [PYSIDE6 + "/QtQuick/pysidequickregistertype.cpp"],
        ),
        "QtDataVisualization": dict(
            glue_hdrs = [PYSIDE6 + "/qtdatavisualization_helper.h"],
            glue_srcs = [PYSIDE6 + "/QtDataVisualization/qtdatavisualization_helper.cpp"],
            qml_plugins = ["@qtdatavis3d//:datavisualizationqmlplugin"],
        ),
        "QtGraphs": dict(
            glue_hdrs = [PYSIDE6 + "/qtgraphs_helper.h"],
            glue_srcs = [PYSIDE6 + "/QtGraphs/qtgraphs_helper.cpp"],
            qml_plugins = ["@qtgraphs//:graphsplugin"],
        ),
        "QtDesigner": dict(
            glue_hdrs = [PYSIDE6 + "/qpydesignerextensions.h"],
            glue_moc_hdrs = [PYSIDE6 + "/qpydesignerextensions.h"],
            glue_srcs = [PYSIDE6 + "/QtDesigner/qpydesignercustomwidgetcollection.cpp"],
        ),
        "QtUiTools": dict(plugins = [":uiplugin"]),
        "QtRemoteObjects": dict(link_libs = [":libpysideremoteobjects"]),
        "QtPositioning": dict(plugins = ["@qtpositioning//:" + p for p in [
            "qtposition_geoclue2",
            "qtposition_nmea",
            "qtposition_positionpoll",
        ]]),
        "QtLocation": dict(
            plugins = ["@qtlocation//:" + p for p in [
                "qtgeoservices_esri",
                "qtgeoservices_itemsoverlay",
                "qtgeoservices_mapbox",
                "qtgeoservices_nokia",
                "qtgeoservices_osm",
            ]],
            # QtPositioning's QML module too: PySide6.QtPositioning itself
            # does not load QtGui.
            qml_plugins = ["@qtpositioning//:positioningquickplugin"],
        ),
        "QtScxml": dict(plugins = ["@qtscxml//:qscxmlecmascriptdatamodel"]),
        "QtCharts": dict(qml_plugins = ["@qtcharts//:qtchartsqml2"]),
        "Qt3DRender": dict(plugins = ["@qt3d//:" + p for p in [
            "openglrenderer",
            "rhirenderer",
            "defaultgeometryloader",
            "gltfgeometryloader",
            "assimpsceneimport",
            "gltfsceneimport",
            "gltfsceneexport",
        ]]),
        # The Qt3D QML modules depend on each other; all are linked here.
        "Qt3DExtras": dict(qml_plugins = ["@qt3d//:" + p for p in [
            "quick3dcoreplugin",
            "quick3drenderplugin",
            "quick3dinputplugin",
            "quick3dlogicplugin",
            "quick3dextrasplugin",
            "quick3danimationplugin",
            "qtquickscene2dplugin",
            "qtquickscene3dplugin",
        ]]),
        "QtMultimedia": dict(
            # The FFmpeg backend, as in the wheel on Linux.
            plugins = ["@qtmultimedia//:qffmpegmediaplugin"],
            qml_plugins = ["@qtmultimedia//:quickmultimedia"],
        ),
        "QtSpatialAudio": dict(qml_plugins = ["@qtmultimedia//:quick3dspatialaudio"]),
        "QtTextToSpeech": dict(
            plugins = ["@qtspeech//:qtexttospeech_speechd"],
            qml_plugins = ["@qtspeech//:ttsqmlplugin"],
        ),
        "QtSensors": dict(
            plugins = ["@qtsensors//:" + p for p in [
                "qtsensors_generic",
                "qtsensors_dummy",
                "qtsensors_iio_sensor_proxy",
            ]],
            qml_plugins = ["@qtsensors//:sensorsquickplugin"],
        ),
        "QtSerialBus": dict(plugins = ["@qtserialbus//:" + p for p in [
            "qtvirtualcanbus",
            "qtsocketcanbus",
            "qtpassthrucanbus",
            "qtpeakcanbus",
            "qttinycanbus",
        ]]),
        "QtWebChannel": dict(qml_plugins = ["@qtwebchannel//:webchannelquickplugin"]),
        "QtWebSockets": dict(qml_plugins = ["@qtwebsockets//:qmlwebsockets"]),
        "QtSql": dict(
            # The SQLite driver, as in the wheel (plugins/sqldrivers).
            plugins = ["@qtbase//:qsqlite"],
        ),
        "QtOpenGL": dict(
            glue_hdrs = native.glob([PYSIDE6 + "/QtOpenGL/glue/*.h"], allow_empty = True),
            glue_srcs = [PYSIDE6 + "/QtOpenGL/glue/utils.cpp"],
        ),
    }
    for m in BUILT_MODULES:
        pyside_module(name = m, **extras.get(m, {}))

def _pyside_pyi_impl(ctx):
    # One process per module, as upstream (a <Module>_pyi target each): with
    # every module imported, a class name that two modules define
    # (QBarDataProxy in QtGraphs and QtDataVisualization) resolves to
    # whichever was loaded first.
    outs = []
    for m in ctx.attr.modules:
        out = ctx.actions.declare_file("PySide6/%s.pyi" % m)
        outs.append(out)
        args = ctx.actions.args()
        args.add(m)
        args.add("--quiet")
        args.add("--outpath", out.dirname)
        ctx.actions.run(
            executable = ctx.executable.generator,
            arguments = [args],
            outputs = [out],
            tools = [ctx.attr.generator[DefaultInfo].files_to_run],
            env = {
                # Importing QtGui and the QML modules needs no display.
                "QT_QPA_PLATFORM": "offscreen",
            },
            mnemonic = "PySidePyi",
            progress_message = "Generating PySide6/%s.pyi" % m,
        )
    return [DefaultInfo(files = depset(outs))]

pyside_pyi = rule(
    implementation = _pyside_pyi_impl,
    doc = """Generates PySide6/<Module>.pyi for `modules` with upstream's
generate_pyi.py, which imports the built modules. The generator is a
target-configuration binary, run on the execution platform (as upstream,
this does not work when cross-compiling).""",
    attrs = {
        "generator": attr.label(executable = True, cfg = "target", mandatory = True),
        "modules": attr.string_list(mandatory = True),
    },
)
