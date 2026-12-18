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
        "append": ["shaders2d.bazel"],
        "drop": [
            "graphsshaders2D_qrc",
            "graphsshaders2D_res",
        ],
        "replace": {
            '"qt_rcc_internal",': '"qt_qsb",\n    "qt_rcc_internal",',
        },
    },
    "qtmultimedia": {
        "remove": [
            "src/multimedia/windows/qcominitializer.cpp",
        ],
        "replace": {
            'copts = common_copts + ["-fobjc-arc"],': "copts = common_copts,",
        },
    },
    "qtquick3d": {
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
