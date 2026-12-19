"""How Qt 6.11.2 differs from the version the overlays are written for (see README.md)."""

DELTAS = {
    "pyside6": {
        "remap": {
            "sources/shiboken6/ApiExtractor": "sources/shiboken6_generator/ApiExtractor",
            "sources/shiboken6/generator": "sources/shiboken6_generator/generator",
            "sources/shiboken6/shiboken_tool.py": "sources/shiboken6_generator/shiboken_tool.py",
        },
    },
    "qtbase": {
        "add": {
            "src/corelib/io/qdataurl.cpp": [
                "src/corelib/io/qiooperation.cpp",
                "src/corelib/io/qrandomaccessasyncfile.cpp",
                "src/corelib/io/qrandomaccessasyncfile_threadpool.cpp",
            ],
            "src/corelib/io/qfilesystemwatcher_fsevents.mm": [
                "src/corelib/io/qrandomaccessasyncfile_darwin.mm",
                "src/corelib/platform/darwin/qdarwinsecurityscopedfileengine.mm",
            ],
            "src/gui/platform/darwin/qappleiconengine.mm": [
                "src/gui/platform/darwin/qapplefileiconengine.mm",
            ],
            "src/corelib/kernel/qwinregistry.cpp": [
                "src/corelib/platform/windows/quniquehandle_types_windows.cpp",
            ],
            "src/plugins/platforms/windows/qwindowswindow.cpp": [
                "src/plugins/platforms/windows/qwindowswindowclassdescription.cpp",
                "src/plugins/platforms/windows/qwindowswindowclassregistry.cpp",
            ],
            "src/corelib/thread/qmutex.cpp": [
                "src/corelib/thread/qatomicwait.cpp",
                "src/corelib/thread/qlatch.cpp",
            ],
            "src/corelib/io/qnoncontiguousbytedevice_p.h": [
                "src/corelib/io/qiooperation_p.h",
                "src/corelib/io/qrandomaccessasyncfile_p.h",
            ],
            "src/gui/accessible/linux/qspidbuscache.cpp": [
                "src/gui/accessible/linux/qspimatchrulematcher.cpp",
            ],
            "src/gui/image/qimage.h": [
                "src/gui/image/qabstractfileiconprovider.h",
                "src/gui/image/qicon.h",
                "src/gui/kernel/qpixelformat.h",
            ],
            "src/plugins/platforms/wayland/qwaylandintegration.cpp": [
                "src/plugins/platforms/wayland/qwaylandsessionmanager.cpp",
            ],
            "src/plugins/platforms/wayland/qwaylandwindow_p.h": [
                "src/plugins/platforms/wayland/qwaylandsessionmanager_p.h",
            ],
            "src/3rdparty/wayland/protocols/pointer-warp/pointer-warp-v1.xml": [
                "src/3rdparty/wayland/protocols/session-management/xx-session-management-v1.xml",
            ],
            "src/widgets/dialogs/qcolordialog.h": [
                "src/widgets/dialogs/qcolorwell_p.h",
            ],
            "src/widgets/accessible/qaccessiblewidgets.cpp": [
                "src/widgets/accessible/qaccessiblecolorwell.cpp",
            ],
        },
        "remove": [
            "src/network/kernel/qnetconmonitor_darwin.mm",
            "src/network/kernel/qnetconmonitor_p.h",
            "src/network/kernel/qnetconmonitor_stub.cpp",
            "src/network/kernel/qnetconmonitor_win.cpp",
        ],
        "lines": {
            "#endif // QTCORE_CONFIG_H": [
                "#define QT_FEATURE_randomgenerator_disable_fallback -1",
                "#define QT_FEATURE_rangemodel 1",
            ],
            "#endif // QTCORE_CONFIG_P_H": [
                "#define QT_FEATURE_liburing -1",
            ],
            "#endif // QTGUI_CONFIG_H": [
                "#if defined(_WIN32) || defined(__APPLE__)",
                "#define QT_FEATURE_xkbcommon -1",
                "#else",
                "#define QT_FEATURE_xkbcommon 1",
                "#endif",
            ],
            "#endif // QTGUI_CONFIG_P_H": [
                "#if defined(__APPLE__)",
                "#define QT_FEATURE_run_opengl_tests -1",
                "#else",
                "#define QT_FEATURE_run_opengl_tests 1",
                "#endif",
                "#define QT_FEATURE_xdg_desktop_portal_file_transfer -1",
            ],
            "#endif // QTNETWORK_CONFIG_P_H": [
                "#define QT_FEATURE_hostinfocache -1",
            ],
        },
    },
    "qtdeclarative": {
        "add": {
            "common_local_defines:QT_NO_QASCONST=1": [
                "QT_NO_URL_CAST_FROM_STRING=1",
            ],
            "src/qml/qml/qqmlnotifier.cpp": [
                "src/qml/qml/qqmlnotifyingblob.cpp",
            ],
            "src/qmlcompiler/qqmljscompilerstatsreporter.cpp": [
                "src/qmlcompiler/qqmljscontextualtypes.cpp",
            ],
            "src/qmlcompiler/qqmljscontextproperties.cpp": [
                "src/qmlcompiler/qqmljsusercontextproperties.cpp",
            ],
            "src/quicktemplates/accessible/qaccessiblequickcontrol.cpp": [
                "src/quicktemplates/accessible/qaccessiblequickapplicationwindow.cpp",
            ],
            "src/quicktemplates/accessible/qaccessiblequickpage.cpp": [
                "src/quicktemplates/accessible/qaccessiblequickpopupitem.cpp",
                "src/quicktemplates/accessible/qaccessiblequickscrollbar.cpp",
            ],
            "src/quicktemplates/qquickdial.cpp": [
                "src/quicktemplates/qquickdoublespinbox.cpp",
            ],
            "src/quicktemplates/qquickdial_p.h": [
                "src/quicktemplates/qquickdoublespinbox_p.h",
            ],
            "src/quicknativestyle/items/qquickstyleitemdial.cpp": [
                "src/quicknativestyle/items/qquickstyleitemdoublespinbox.cpp",
            ],
            "src/quicknativestyle/items/qquickstyleitemdial.h": [
                "src/quicknativestyle/items/qquickstyleitemdoublespinbox.h",
            ],
            "src/qmldebug/qv4debugclient_p.h": [
                "src/qmldebug/qqmlprofilerqtdwriter_p.h",
            ],
            "src/qmlls/qlanguageserver_p.h": [
                "src/qmlls/qprocessscheduler_p.h",
            ],
            "src/qmlls/qqmlcodemodel_p.h": [
                "src/qmlls/qqmlcodemodelmanager_p.h",
            ],
        },
        "lines": {
            'name = "quickcontrols2",': [
                '    moc_srcs = ["src/quickcontrols/qquickstyleplugin.cpp"],',
            ],
            "#endif // QT_QML_CONFIG_P_H": [
                "#define QT_FEATURE_qmlcontextpropertydump 1",
            ],
        },
    },
    "qtgraphs": {
        "add": {
            "USE_SPLINEGRAPH": [
                "USE_CUSTOMGRAPH",
            ],
            "src/graphs2d/barchart/qbarseries.cpp": [
                "src/graphs2d/customchart/qcustomseries.cpp",
                "src/graphs2d/customchart/qcustomseriesdata.cpp",
            ],
            "src/graphs2d/barchart/qbarseries.h": [
                "src/graphs2d/customchart/qcustomseries.h",
                "src/graphs2d/customchart/qcustomseriesdata_p.h",
            ],
            "src/graphs2d/qsgrenderer/barsrenderer.cpp": [
                "src/graphs2d/qsgrenderer/customrenderer.cpp",
            ],
            "src/graphs2d/qsgrenderer/barsrenderer_p.h": [
                "src/graphs2d/qsgrenderer/customrenderer_p.h",
            ],
        },
        "append": ["shaders2d.bazel"],
        "drop": [
            "graphsshaders2D_qrc",
            "graphsshaders2D_res",
        ],
        "replace": {
            '"qt_rcc_internal",': '"qt_qsb",\n    "qt_rcc_internal",',
        },
        "lines": {
            "#define QT_FEATURE_graphs_3d 1": [
                "#define QT_FEATURE_graphs_2d_custom 1",
                "#define QT_FEATURE_graphs_2d_high_performance_backend -1",
                "#define QT_FEATURE_graphs_2d_high_quality_backend 1",
            ],
        },
    },
    "qtlottie": {
        "append": ["config.bazel"],
        "replace": {
            '"qt_export_header",': '"qt_config_header",\n    "qt_export_header",',
            'extra_deps = [":lottie_export"],': 'extra_deps = [":lottie_config", ":lottie_export"],\n    extra_private_hdrs = [":lottie_config"],',
        },
    },
    "qtmultimedia": {
        "add": {
            "src/plugins/multimedia/ffmpeg/darwin/qavfsamplebufferdelegate.mm": [
                "src/plugins/multimedia/ffmpeg/darwin/qffmpegdarwinhwframehelpers.mm",
            ],
            "src/spatialaudio/qaudioengine.cpp": [
                "src/spatialaudio/qaudioengine_threaded.cpp",
            ],
        },
        "remove": [
            "src/multimedia/windows/qcominitializer.cpp",
        ],
        "replace": {
            'copts = common_copts + ["-fobjc-arc"],': "copts = common_copts,",
            'srcs = ["src/multimedia/windows/qwindows_wasapi_warmup_client.cpp"],': 'srcs = ["src/multimedia/windows/qwindows_wasapi_warmup_client.cpp", "src/multimedia/windows/qwindowsaudiodevices.cpp"],',
        },
    },
    "qtquick3d": {
        "add": {
            "hdrs:tools/lightmapviewer/lightmapviewerhelpers.h": [
                "tools/lightmapviewer/lightmapmesh.h",
            ],
            "moc_hdrs:tools/lightmapviewer/lightmapfile.h": [
                "tools/lightmapviewer/lightmapmesh.h",
            ],
            "src/helpers/qquick3dtexturedatafrontend.cpp": [
                "src/helpers/qquick3drenderoutputprovider.cpp",
                "src/helpers/qquick3dsimplequadrenderpass.cpp",
            ],
            "src/helpers/qquick3dtexturedatafrontend_p.h": [
                "src/helpers/qquick3drenderoutputprovider_p.h",
                "src/helpers/qquick3dsimplequadrenderpass_p.h",
            ],
            "src/quick3d/extensions/qquick3dextensionhelpers.cpp": [
                "src/quick3d/extensions/qquick3dtextureproviderextension.cpp",
            ],
            "src/quick3d/extensions/qquick3drenderextensions.h": [
                "src/quick3d/extensions/qquick3dtextureproviderextension.h",
            ],
            "src/quick3d/qquick3dlightmapbaker.cpp": [
                "src/quick3d/qquick3dcontentlayer.cpp",
            ],
            "src/quick3d/qquick3dlightmapbaker_p.h": [
                "src/quick3d/qquick3dcontentlayer_p.h",
            ],
            "src/quick3d/qquick3dreflectionprobe.cpp": [
                "src/quick3d/qquick3drenderpass.cpp",
            ],
            "src/quick3d/qquick3dreflectionprobe_p.h": [
                "src/quick3d/qquick3drenderpass_p.h",
            ],
            "src/quick3dparticles/qquick3dparticlelineparticle.cpp": [
                "src/quick3dparticles/qquick3dparticlesceneshape.cpp",
            ],
            "src/quick3dparticles/qquick3dparticlelineparticle_p.h": [
                "src/quick3dparticles/qquick3dparticlesceneshape_p.h",
            ],
            "src/runtimerender/graphobjects/qssgrenderroot.cpp": [
                "src/runtimerender/graphobjects/qssgrenderuserpass.cpp",
            ],
            "src/runtimerender/qssgdebugdrawsystem.cpp": [
                "src/runtimerender/qssguserrenderpassmanager.cpp",
            ],
            "src/runtimerender/qssgrenderreflectionmap.cpp": [
                "src/runtimerender/qssgrendermotionvectormap.cpp",
            ],
            "tools/lightmapviewer/lightmapviewerhelpers.cpp": [
                "tools/lightmapviewer/lightmapmesh.cpp",
            ],
        },
        "remove": [
            "tools/materialeditor/message.cpp",
            "tools/materialeditor/resourceclient.cpp",
            "tools/materialeditor/resourceclient.h",
            "tools/materialeditor/resourceserver.cpp",
            "tools/materialeditor/resourceserver.h",
        ],
        "replace": {
            "in _PARTICLE_SHADER_TARGETS": "in []",
        },
    },
    "qtsvg": {
        "add": {
            "src/svg/animation/qsvgabstractanimation.cpp": [
                "src/svg/animation/qsvgeasinginterface.cpp",
            ],
            "src/svg/css/qsvgcssproperties.cpp": [
                "src/svg/css/animation/qsvgcsseasing.cpp",
            ],
        },
        "rename": {
            "src/svg/qsvgtinydocument.cpp": "src/svg/qsvgdocument.cpp",
        },
    },
    "qttools": {
        "add": {
            "src/designer/src/designer/designer_enums.h": [
                "src/shared/helpclient/helpclient.h",
            ],
            "src/designer/src/designer": [
                "src/shared/helpclient",
            ],
            "src/designer/src/designer/assistantclient.cpp": [
                "src/shared/helpclient/helpclient.cpp",
            ],
            "src/linguist/linguist/globals.h": [
                "src/linguist/linguist/machinetranslationdialog.h",
                "src/linguist/shared/auto-translation/machinetranslator.h",
                "src/linguist/shared/auto-translation/ollama.h",
                "src/linguist/shared/auto-translation/openaicompatible.h",
                "src/linguist/shared/auto-translation/translationprotocol.h",
                "src/linguist/shared/auto-translation/translationsettings.h",
                "src/linguist/shared/auto-translation/translationutils.h",
                "src/linguist/shared/validator.h",
                "src/shared/helpclient/assistantclient.h",
                "src/shared/helpclient/helpclient.h",
            ],
            "src/linguist/linguist": [
                "src/linguist/shared",
                "src/shared/helpclient",
            ],
            "src/linguist/shared/xmlparser.cpp": [
                "src/linguist/shared/auto-translation/machinetranslator.cpp",
                "src/linguist/shared/auto-translation/ollama.cpp",
                "src/linguist/shared/auto-translation/openaicompatible.cpp",
                "src/linguist/shared/auto-translation/translationsettings.cpp",
                "src/linguist/shared/auto-translation/translationutils.cpp",
                "src/linguist/shared/validator.cpp",
                "src/shared/helpclient/assistantclient.cpp",
                "src/shared/helpclient/helpclient.cpp",
            ],
            "src/linguist/linguist/translationsettingsdialog.cpp": [
                "src/linguist/linguist/machinetranslationdialog.cpp",
            ],
            "moc_hdrs:src/linguist/linguist/translationsettingsdialog.h": [
                "src/linguist/linguist/machinetranslationdialog.h",
                "src/linguist/shared/auto-translation/machinetranslator.h",
                "src/shared/helpclient/assistantclient.h",
            ],
            "src/linguist/linguist/translationsettings.ui": [
                "src/linguist/linguist/machinetranslationdialog.ui",
            ],
            ":linguist_app_ui": [
                "@qtbase//:network",
            ],
        },
        "append": ["linguist.bazel"],
        "drop": [
            "lconvert",
            "lprodump",
            "lprodump_proparser_resources",
            "lrelease",
            "lrelease_pro",
            "lupdate",
            "lupdate_pro",
        ],
        "remove": [
            "src/linguist/shared/ioutils.h",
            "src/linguist/shared/profileevaluator.h",
            "src/linguist/shared/profileutils.h",
            "src/linguist/shared/proitems.h",
            "src/linguist/shared/projectdescriptionreader.h",
            "src/linguist/shared/qmake_global.h",
            "src/linguist/shared/qmakeevaluator.h",
            "src/linguist/shared/qmakeevaluator_p.h",
            "src/linguist/shared/qmakeglobals.h",
            "src/linguist/shared/qmakeparser.h",
            "src/linguist/shared/qmakevfs.h",
            "src/linguist/shared/qrcreader.h",
            "src/linguist/shared/registry_p.h",
            "src/linguist/shared/runqttool.h",
        ],
        "rename": {
            "src/designer/src/designer/assistantclient.cpp": "src/shared/helpclient/assistantclient.cpp",
            "src/designer/src/designer/assistantclient.h": "src/shared/helpclient/assistantclient.h",
        },
    },
    "qtvirtualkeyboard": {
        "lines": {
            '"QT_VIRTUALKEYBOARD_DESKTOP",': [
                '        "QT_VIRTUALKEYBOARD_DEFAULT_LAYOUTS_DIR=\\\\\\"qrc:/qt-project.org/imports/QtQuick/VirtualKeyboard/Layouts\\\\\\"",',
            ],
        },
        "rename": {
            "src/plugins/hangul/hangul_p.h": "src/plugins/hangul/hangul.h",
            "src/plugins/hangul/hangulinputmethod_p.h": "src/plugins/hangul/hangulinputmethod.h",
            "src/plugins/openwnn/openwnninputmethod_p.h": "src/plugins/openwnn/openwnninputmethod.h",
            "src/plugins/pinyin/pinyindecoderservice_p.h": "src/plugins/pinyin/pinyindecoderservice.h",
            "src/plugins/pinyin/pinyininputmethod_p.h": "src/plugins/pinyin/pinyininputmethod.h",
            "src/plugins/tcime/tcinputmethod_p.h": "src/plugins/tcime/tcinputmethod.h",
            "src/plugins/thai/thaiinputmethod_p.h": "src/plugins/thai/thaiinputmethod.h",
        },
    },
    "qtwayland": {
        "add": {
            "srcs:src/imports/texture-sharing-extension/plugin.cpp": [
                "src/imports/texture-sharing-extension/plugin_p.h",
            ],
        },
    },
    "qtwebchannel": {
        "rename": {
            "examples/webchannel/shared/qwebchannel.js": "src/webchannel/qwebchannel.js",
        },
    },
    "qtwebview": {
        "add": {
            "src/webview/qwebviewplugin.cpp": [
                "src/webview/qwebviewsettings.cpp",
            ],
            "src/webview/qwebviewplugin_p.h": [
                "src/webview/qwebview.h",
                "src/webview/qwebviewloadinginfo.h",
                "src/webview/qwebviewsettings.h",
            ],
        },
        "remove": [
            "src/webview/qabstractwebview_p.h",
        ],
        "rename": {
            "src/webview/qwebviewloadrequest.cpp": "src/webview/qwebviewloadinginfo.cpp",
        },
    },
    "shiboken6": {
        "add": {
            "clangparser/clangparser.cpp": [
                "clangparser/clangtype.cpp",
                "clangparser/triplet.cpp",
            ],
            "typesystemparser.cpp": [
                "abstractmetabuilder_testutil.cpp",
            ],
        },
        "replace": {
            'local_defines = ["QT_LEAN_HEADERS=1"],': 'local_defines = ["LLVM_VERSION=LLVM_VERSION_MAJOR", "QT_LEAN_HEADERS=1"],\n    cxxopts = ["-include", "llvm/Config/llvm-config.h"],',
        },
        "remap": {
            "sources/shiboken6/ApiExtractor": "sources/shiboken6_generator/ApiExtractor",
            "sources/shiboken6/generator": "sources/shiboken6_generator/generator",
            "sources/shiboken6/shiboken_tool.py": "sources/shiboken6_generator/shiboken_tool.py",
        },
    },
}
