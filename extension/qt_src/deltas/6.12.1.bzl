"""How Qt 6.12.1 differs from the version the overlays are written for (see README.md)."""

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
            "src/corelib/time/qdatetimeparser.cpp": [
                "src/corelib/parse/qtparseqttemporalformat.cpp",
                "src/corelib/parse/qtparsetemporal.cpp",
                "src/corelib/parse/qtparsetimezone.cpp",
                "src/corelib/time/qttemporalpattern.cpp",
            ],
            "src/gui/image/qimage.cpp": [
                "src/gui/image/qa8image.cpp",
            ],
            # moc
            "src/gui/image/qimage.h": [
                "src/gui/image/qabstractfileiconprovider.h",
                "src/gui/image/qicon.h",
                "src/gui/kernel/qpixelformat.h",
            ],
            "src/gui/accessible/linux/qspidbuscache.cpp": [
                "src/gui/accessible/linux/qspimatchrulematcher.cpp",
            ],
            # moc (QColorWell and QWellArray moved out of qcolordialog.cpp)
            "src/widgets/dialogs/qcolordialog.h": [
                "src/widgets/dialogs/qcolorwell_p.h",
            ],
            "src/gui/util/qktxhandler.cpp": [
                "src/gui/util/qguisvg.cpp",
            ],
            "src/plugins/platforms/wayland/qwaylandintegration.cpp": [
                "src/plugins/platforms/wayland/qwaylandsessionmanager.cpp",
            ],
            "src/plugins/platforms/wayland/shared/qwaylandmimehelper.cpp": [
                "src/plugins/platforms/wayland/shared/qwaylandpipewritehelper.cpp",
            ],
            # moc
            "src/plugins/platforms/wayland/qwaylandwindow_p.h": [
                "src/plugins/platforms/wayland/qwaylandsessionmanager_p.h",
            ],
            "src/3rdparty/wayland/protocols/pointer-warp/pointer-warp-v1.xml": [
                "src/3rdparty/wayland/protocols/session-management/xdg-session-management-v1.xml",
            ],
            "src/network/ssl/qsslsocket.cpp": [
                "src/network/ssl/qsslkeyingmaterial.cpp",
            ],
            "src/corelib/io/qnoncontiguousbytedevice_p.h": [
                "src/corelib/io/qiooperation_p.h",
                "src/corelib/io/qrandomaccessasyncfile_p.h",
                "src/corelib/time/qttemporalpattern_p.h",
            ],
            "src/gui/kernel/qwindow.h": [
                "src/gui/kernel/qwindow_p.h",
            ],
            "src/widgets/accessible/qaccessiblewidgets.cpp": [
                "src/widgets/accessible/qaccessiblecolorwell.cpp",
            ],
        },
        "remove": [
            # Qt no longer builds the bundled SQLite with it (SQLite 3.54 needs sqlite3_incomplete)
            "SQLITE_OMIT_COMPLETE",
            "src/corelib/thread/qmutex_mac.cpp",
            "src/network/kernel/qnetconmonitor_darwin.mm",
            "src/network/kernel/qnetconmonitor_p.h",
            "src/network/kernel/qnetconmonitor_stub.cpp",
            "src/network/kernel/qnetconmonitor_win.cpp",
        ],
        "rename": {
            "src/plugins/platforms/xcb/qt_xlib_wrapper.c": "src/plugins/platforms/xcb/qt_xlib_wrapper.cpp",
        },
        # The configure paths of QLibraryInfo are UTF-16
        "replace": {
            'R"qconfig(': 'uR"qconfig(',
        },
        # Features new in Qt 6.12 (configure.cmake)
        "lines": {
            "#endif // QT_QCONFIG_H": [
                "#define QT_FEATURE_static_compiler_runtime -1",
                "#define QT_FEATURE_test_auto 1",
                "#define QT_FEATURE_test_baseline -1",
                "#define QT_FEATURE_test_squish 1",
            ],
            "#endif // QT_QCONFIG_P_H": [
                "#define QT_FEATURE_clang_module_maps -1",
                "#define QT_FEATURE_optimized_tools -1",
                "#define QT_FEATURE_swift_interop -1",
            ],
            "#endif // QTCORE_CONFIG_H": [
                "#define QT_FEATURE_randomgenerator_disable_fallback -1",
                "#define QT_FEATURE_rangemodel 1",
            ],
            # xkbcommon became public (qguiapplication_platform.h); it stays in the private header too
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
            "#endif // QTCORE_CONFIG_P_H": [
                "#define QT_FEATURE_hitrace -1",
                "#define QT_FEATURE_liburing -1",
                "#define QT_FEATURE_qqnx_eventfd -1",
            ],
            # glibc reloads resolv.conf itself (RES_NORELOAD), Darwin and Windows disable it
            "#endif // QTNETWORK_CONFIG_P_H": [
                "#define QT_FEATURE_harmony_dnsresolver -1",
                "#define QT_FEATURE_hostinfocache -1",
            ],
        },
    },
    "qtdeclarative": {
        "add": {
            "src/qmlls/qlanguageserver_p.h": [
                "src/qmlls/qprocessscheduler_p.h",
            ],
            "src/qmlls/qqmlcodemodel_p.h": [
                "src/qmlls/qqmlcodemodelmanager_p.h",
            ],
            "src/qmlls/qqmllintsuggestions_p.h": [
                "src/qmlls/qqmlprogresssupport_p.h",
            ],
            # QT_EXTRA_INTERNAL_TARGET_DEFINES of .cmake.conf: without it, QUrl = {} is ambiguous.
            "common_local_defines:QT_NO_QASCONST=1": [
                "QT_NO_URL_CAST_FROM_STRING=1",
            ],
            "src/effects/data/shaders/rectangularshadow.frag": [
                "src/effects/data/shaders/rectangularshadow4r.frag",
            ],
            "src/qml/qml/qqmlcustomparser.cpp": [
                "src/qml/qml/qqmldata.cpp",
            ],
            "src/qml/qml/qqmlnotifier.cpp": [
                "src/qml/qml/qqmlnotifyingblob.cpp",
            ],
            "src/qmlcompiler/qqmljscompilerstatsreporter.cpp": [
                "src/qmlcompiler/qqmljscontextualtypes.cpp",
            ],
            "src/qmlcompiler/qqmljsloggingutils.cpp": [
                "src/qmlcompiler/qqmljslookupsignatures.cpp",
            ],
            "src/qmlmodels/sfpm/filters/qqmlfiltercompositor.cpp": [
                "src/qmlmodels/sfpm/filters/qqmlanyoffilter.cpp",
                "src/qmlmodels/sfpm/filters/qqmlcompositefilterbase.cpp",
            ],
            "src/qmlmodels/sfpm/filters/qqmlfunctionfilter.cpp": [
                "src/qmlmodels/sfpm/filters/qqmlrangefilter.cpp",
            ],
            "src/qmlmodels/sfpm/filters/qqmlrolefilter.cpp": [
                "src/qmlmodels/sfpm/filters/qqmlalloffilter.cpp",
            ],
            "src/qmlmodels/sfpm/filters/qqmlvaluefilter.cpp": [
                "src/qmlmodels/sfpm/filters/qqmlregexpfilter.cpp",
            ],
            # moc
            "src/qmlmodels/sfpm/filters/qqmlvaluefilter_p.h": [
                "src/qmlmodels/sfpm/filters/qqmlalloffilter_p.h",
                "src/qmlmodels/sfpm/filters/qqmlanyoffilter_p.h",
                "src/qmlmodels/sfpm/filters/qqmlcompositefilterbase_p.h",
                "src/qmlmodels/sfpm/filters/qqmlrangefilter_p.h",
                "src/qmlmodels/sfpm/filters/qqmlregexpfilter_p.h",
            ],
            # moc (src/quick globs its sources)
            "src/quick/items/qquickcolorgroup_p.h": [
                "src/quick/util/qquickattachedpropertypropagator_p.h",
                "src/quick/util/qquickcolor_p.h",
            ],
            "src/quickcontrolsimpl/qquickitemgroup.cpp": [
                "src/quickcontrolsimpl/qquickmenuitemiconlabel.cpp",
            ],
            "src/quickcontrolsimpl/qquickitemgroup_p.h": [
                "src/quickcontrolsimpl/qquickmenuitemiconlabel_p.h",
            ],
            "src/quicktemplates/accessible/qaccessiblequickcontrol.cpp": [
                "src/quicktemplates/accessible/qaccessiblequickapplicationwindow.cpp",
            ],
            "src/quicktemplates/accessible/qaccessiblequickpage.cpp": [
                "src/quicktemplates/accessible/qaccessiblequickpopupitem.cpp",
                "src/quicktemplates/accessible/qaccessiblequickscrollbar.cpp",
                "src/quicktemplates/accessible/qaccessiblequickslider.cpp",
            ],
            "src/quicktemplates/qquickdial.cpp": [
                "src/quicktemplates/qquickdoublespinbox.cpp",
            ],
            "src/quicktemplates/qquickdial_p.h": [
                "src/quicktemplates/qquickdoublespinbox_p.h",
            ],
            # moc
            "src/qmldebug/qv4debugclient_p.h": [
                "src/qmldebug/qqmldebugcommandlistener_p.h",
                "src/qmldebug/qqmldebugconsole_p.h",
                "src/qmldebug/qqmlprofilerqtdwriter_p.h",
                "src/qmldebug/qquickeventreplayclient_p.h",
            ],
            "src/quicknativestyle/items/qquickstyleitemdial.cpp": [
                "src/quicknativestyle/items/qquickstyleitemdoublespinbox.cpp",
            ],
            "src/quicknativestyle/items/qquickstyleitemdial.h": [
                "src/quicknativestyle/items/qquickstyleitemdoublespinbox_p.h",
            ],
            # QmlLintPrivate (qmllint.bazel)
            ":qmlls_sync_headers": [
                ":qmllintprivate",
            ],
        },
        "append": [
            "effects.bazel",
            "fluentwinui3.bazel",
            "ios.bazel",
            "nativestyle.bazel",
            "qmllint.bazel",
            "qmlpreview.bazel",
        ],
        "drop": [
            "effects_qrc",
            "qmldbg_preview",
            "qmllint",
            "quickcontrols2fluentwinui3",
            "quickcontrols2ios",
            "quicknativestyle",
        ],
        "remap": {
            "src/quicknativestyle": "src/quickcontrols/quicknativestyle",
        },
        "lines": {
            # Qt 6.12 includes "<stem>.moc" in these sources.
            'name = "quickcontrols2",': [
                '    moc_srcs = ["src/quickcontrols/qquickstyleplugin.cpp"],',
            ],
            'name = "quicktemplates2",': [
                '    moc_srcs = ["src/quicktemplates/qquickpopup.cpp"],',
            ],
            "#endif // QT_QML_CONFIG_P_H": [
                "#define QT_FEATURE_qmlcontextpropertydump 1",
            ],
            '"src/quickvectorimage/qquickvectorimage_p_p.h",': [
                '        "src/quickvectorimage/qquickvectorimageincubator_p.h",',
                '        "src/quickvectorimage/qquickvectorimageincubator_p_p.h",',
            ],
        },
        "remove": [
            # Moved to QtQuick (src/quick/util)
            "src/quickcontrolsimpl/qquickcolor.cpp",
            "src/quickcontrolsimpl/qquickcolor_p.h",
            # Moved to QmlLintPrivate (qmllint.bazel)
            "src/qmlcompiler/qqmljscontextproperties.cpp",
            "src/qmlcompiler/qqmljslinter.cpp",
            "src/qmlcompiler/qqmljslintercodegen.cpp",
            "src/qmlcompiler/qqmljslintervisitor.cpp",
            "src/qmlcompiler/qqmljsliteralbindingcheck.cpp",
            "src/qmlcompiler/qqmljsvaluetypefromstringcheck.cpp",
        ],
        "replace": {
            'srcs = ["src/quickvectorimage/qquickvectorimage.cpp"],': 'srcs = ["src/quickvectorimage/qquickvectorimage.cpp", "src/quickvectorimage/qquickvectorimageincubator.cpp"],',
            'moc_hdrs = ["src/quickvectorimage/qquickvectorimage_p.h"],': 'moc_hdrs = ["src/quickvectorimage/qquickvectorimage_p.h", "src/quickvectorimage/qquickvectorimageincubator_p.h"],',
        },
        "rename": {
            "src/effects/data/BlurItem.qml": "src/effects/BlurItem.qml",
            # QuickNativeStyle (macOS and Windows): private headers, and the QStyle copy became qqc2q*
            "src/quicknativestyle/items/qquickstyleitem.h": "src/quicknativestyle/items/qquickstyleitem_p.h",
            "src/quicknativestyle/items/qquickstyleitembutton.h": "src/quicknativestyle/items/qquickstyleitembutton_p.h",
            "src/quicknativestyle/items/qquickstyleitemcheckbox.h": "src/quicknativestyle/items/qquickstyleitemcheckbox_p.h",
            "src/quicknativestyle/items/qquickstyleitemcheckdelegate.h": "src/quicknativestyle/items/qquickstyleitemcheckdelegate_p.h",
            "src/quicknativestyle/items/qquickstyleitemcombobox.h": "src/quicknativestyle/items/qquickstyleitemcombobox_p.h",
            "src/quicknativestyle/items/qquickstyleitemdelaybutton.h": "src/quicknativestyle/items/qquickstyleitemdelaybutton_p.h",
            "src/quicknativestyle/items/qquickstyleitemdial.h": "src/quicknativestyle/items/qquickstyleitemdial_p.h",
            "src/quicknativestyle/items/qquickstyleitemframe.h": "src/quicknativestyle/items/qquickstyleitemframe_p.h",
            "src/quicknativestyle/items/qquickstyleitemgroupbox.h": "src/quicknativestyle/items/qquickstyleitemgroupbox_p.h",
            "src/quicknativestyle/items/qquickstyleitemprogressbar.h": "src/quicknativestyle/items/qquickstyleitemprogressbar_p.h",
            "src/quicknativestyle/items/qquickstyleitemradiobutton.h": "src/quicknativestyle/items/qquickstyleitemradiobutton_p.h",
            "src/quicknativestyle/items/qquickstyleitemradiodelegate.h": "src/quicknativestyle/items/qquickstyleitemradiodelegate_p.h",
            "src/quicknativestyle/items/qquickstyleitemscrollbar.h": "src/quicknativestyle/items/qquickstyleitemscrollbar_p.h",
            "src/quicknativestyle/items/qquickstyleitemsearchfield.h": "src/quicknativestyle/items/qquickstyleitemsearchfield_p.h",
            "src/quicknativestyle/items/qquickstyleitemslider.h": "src/quicknativestyle/items/qquickstyleitemslider_p.h",
            "src/quicknativestyle/items/qquickstyleitemspinbox.h": "src/quicknativestyle/items/qquickstyleitemspinbox_p.h",
            "src/quicknativestyle/items/qquickstyleitemtextfield.h": "src/quicknativestyle/items/qquickstyleitemtextfield_p.h",
            "src/quicknativestyle/items/qquickstyleitemtreeindicator.h": "src/quicknativestyle/items/qquickstyleitemtreeindicator_p.h",
            "src/quicknativestyle/qstyle/qquickcommonstyle.cpp": "src/quicknativestyle/qstyle/qqc2qcommonstyle.cpp",
            "src/quicknativestyle/qstyle/qquickcommonstyle.h": "src/quicknativestyle/qstyle/qqc2qcommonstyle_p.h",
            "src/quicknativestyle/qstyle/qquickdrawutil.cpp": "src/quicknativestyle/qstyle/qqc2qdrawutil.cpp",
            "src/quicknativestyle/qstyle/qquicknativestyle.cpp": "src/quicknativestyle/qstyle/qqc2qnativestyle.cpp",
            "src/quicknativestyle/qstyle/qquickstyle.cpp": "src/quicknativestyle/qstyle/qqc2qstyle.cpp",
            "src/quicknativestyle/qstyle/qquickstyle.h": "src/quicknativestyle/qstyle/qqc2qstyle_p.h",
            "src/quicknativestyle/qstyle/qquickstylehelper.cpp": "src/quicknativestyle/qstyle/qqc2qstylehelper.cpp",
            "src/quicknativestyle/qstyle/qquickstyleoption.cpp": "src/quicknativestyle/qstyle/qqc2qstyleoption.cpp",
            "src/quicknativestyle/util/qquickfocusframe.h": "src/quicknativestyle/util/qquickfocusframe_p.h",
        },
    },
    "qtgraphs": {
        "add": {
            "USE_SPLINEGRAPH": [
                "USE_CUSTOMGRAPH",
            ],
            "src/graphs2d/axis/valueaxis/qvalueaxis.cpp": [
                "src/graphs2d/axis/logvalueaxis/qlogvalueaxis.cpp",
            ],
            "src/graphs2d/axis/valueaxis/qvalueaxis.h": [
                "src/graphs2d/axis/logvalueaxis/qlogvalueaxis.h",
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
        "add": {
            "src/lottie/qlottiegfill_p.h": ["src/lottie/qlottiegradientholder_p.h"],
            "src/lottie/qlottiegroup_p.h": ["src/lottie/qlottiegstroke_p.h"],
            "src/lottie/qlottieprecomplayer_p.h": ["src/lottie/qlottieprecomposition_p.h"],
            "src/lottie/qlottiestroke_p.h": ["src/lottie/qlottietextlayer_p.h"],
            "src/qml/qlottieanimation_p.h": ["src/qml/qlottievectorimagecontroller_p.h"],
        },
        "append": ["lottie.bazel"],
        "drop": ["lottie"],
        "replace": {
            '"qt_export_header",': '"qt_config_header",\n    "qt_export_header",',
            'extra_deps = [":lottie_export"],': 'extra_deps = [":lottie_config", ":lottie_export"],\n    extra_private_hdrs = [":lottie_config"],',
        },
    },
    "qtmultimedia": {
        "add": {
            "src/multimedia/audio/qaudiodecoder.cpp": [
                "src/multimedia/audio/qdrawavaudiodecoder.cpp",
            ],
            "src/multimedia/qmediaframeinput.cpp": [
                "src/multimedia/qmultimedia_source_resolver.cpp",
            ],
            "src/multimedia/qsymbolsresolveutils.cpp": [
                "src/multimedia/video/qeglimagefunctions.cpp",
            ],
            "src/multimedia/qthreadlocalrhi.cpp": [
                "src/multimedia/qsurfacecapturegrabber.cpp",
            ],
            "src/multimedia/recording/qwindowcapture.h": [
                "src/multimedia/qsurfacecapturegrabber_p.h",
            ],
            "src/multimedia/video/qmemoryvideobuffer.cpp": [
                "src/multimedia/video/qmultimedia_drm_support.cpp",
                "src/multimedia/video/qmultimedia_gl_support.cpp",
                "src/multimedia/video/qmultimedia_vulkan_support.cpp",
            ],
            "src/multimedia/windows/qwmf_support.cpp": [
                "src/multimedia/windows/qwindowsd3d11rhitextureimporter.cpp",
                "src/multimedia/windows/qwindowsd3d11texturebridge.cpp",
                "src/multimedia/windows/qwindowsd3d11texturereadback.cpp",
            ],
            "src/multimediaquick/qquickscreencapture.cpp": [
                "src/multimediaquick/qqmlcontext_source_resolver.cpp",
            ],
            "src/multimediaquick/qquickvideooutput.cpp": [
                "src/multimediaquick/qquickwindowcapture.cpp",
            ],
            "src/multimediaquick/qquickvideooutput_p.h": [
                "src/multimediaquick/qquickwindowcapture_p.h",
            ],
            "src/plugins/multimedia/ffmpeg/darwin/qffmpeghwaccel_videotoolbox.mm": [
                "src/plugins/multimedia/ffmpeg/darwin/qffmpegdarwinhwframehelpers.mm",
            ],
            "src/plugins/multimedia/ffmpeg/qffmpegcodecstorage.cpp": [
                "src/plugins/multimedia/ffmpeg/qffmpegcertificateutils.cpp",
            ],
            "src/plugins/multimedia/ffmpeg/recordingengine/qffmpegencoderthread.cpp": [
                "src/plugins/multimedia/ffmpeg/recordingengine/qffmpegframerateadapter.cpp",
            ],
            "src/plugins/multimedia/windows/common/mfmetadata.cpp": [
                "src/plugins/multimedia/windows/common/qwindowsasfpicture.cpp",
            ],
            "src/spatialaudio/qaudioengine.cpp": [
                "src/spatialaudio/qaudioengine_threaded.cpp",
                "src/spatialaudio/qaudioengine_withplayer.cpp",
                "src/spatialaudio/qspatialaudiosound.cpp",
            ],
        },
        "remove": [
            # Now src/multimedia/qsurfacecapturegrabber.cpp, in QtMultimedia itself.
            "src/plugins/multimedia/ffmpeg/qffmpegsurfacecapturegrabber.cpp",
            "src/plugins/multimedia/ffmpeg/qffmpegsurfacecapturegrabber_p.h",
            "src/multimedia/platform/qgstreamer_platformspecificinterface.cpp",
            "src/multimedia/windows/qcominitializer.cpp",
            # Replaced by ScreenCaptureKit in 6.12, which is unavailable in the hermetic macOS SDK.
            "src/plugins/multimedia/ffmpeg/darwin/qavfscreencapture.mm",
            "src/plugins/multimedia/ffmpeg/darwin/qavfscreencapture_p.h",
            "src/plugins/multimedia/ffmpeg/darwin/qcgcapturablewindows.mm",
            "src/plugins/multimedia/ffmpeg/darwin/qcgwindowcapture.mm",
            "src/plugins/multimedia/ffmpeg/darwin/qcgwindowcapture_p.h",
        ],
        "rename": {
            "src/multimedia/audio/qautoresetevent_kqueue.cpp": "src/multimedia/support/qautoresetevent_kqueue.cpp",
            "src/multimedia/audio/qautoresetevent_kqueue_p.h": "src/multimedia/support/qautoresetevent_kqueue_p.h",
            "src/multimedia/audio/qautoresetevent_linux.cpp": "src/multimedia/support/qautoresetevent_linux.cpp",
            "src/multimedia/audio/qautoresetevent_linux_p.h": "src/multimedia/support/qautoresetevent_linux_p.h",
            "src/multimedia/audio/qautoresetevent_pipe.cpp": "src/multimedia/support/qautoresetevent_pipe.cpp",
            "src/multimedia/audio/qautoresetevent_pipe_p.h": "src/multimedia/support/qautoresetevent_pipe_p.h",
            "src/multimedia/audio/qautoresetevent_win32.cpp": "src/multimedia/support/qautoresetevent_win32.cpp",
            "src/multimedia/audio/qautoresetevent_win32_p.h": "src/multimedia/support/qautoresetevent_win32_p.h",
            "src/multimedia/darwin/qcoreaudioutils.cpp": "src/multimedia/coreaudio/qcoreaudioutils.cpp",
            "src/multimedia/darwin/qdarwinaudiodevice.cpp": "src/multimedia/coreaudio/qcoreaudiodevice.cpp",
            "src/multimedia/darwin/qdarwinaudiodevices.mm": "src/multimedia/coreaudio/qcoreaudiodevices.mm",
            "src/multimedia/darwin/qdarwinaudiosink.mm": "src/multimedia/coreaudio/qcoreaaudiosink.mm",
            "src/multimedia/darwin/qdarwinaudiosource.mm": "src/multimedia/coreaudio/qcoreaaudiosource.mm",
            "src/multimedia/darwin/qmacosaudiodatautils.cpp": "src/multimedia/coreaudio/qmacosaudiodatautils.cpp",
        },
        "replace": {
            '"src/multimedia/darwin/*.h",': '"src/multimedia/coreaudio/*.h",\n    "src/multimedia/darwin/*.h",\n    "src/multimedia/support/*.h",',
            'copts = common_copts + ["-fobjc-arc"],': "copts = common_copts,",
            'srcs = ["src/multimedia/windows/qwindows_wasapi_warmup_client.cpp"],': 'srcs = ["src/multimedia/windows/qwindows_wasapi_warmup_client.cpp", "src/multimedia/windows/qwindowsaudiodevices.cpp"],',
        },
        "lines": {
            "#define QT_FEATURE_mmrenderer -1": [
                "#define QT_FEATURE_gstreamer_qt_api -1",
            ],
            "#define QT_FEATURE_pipewire -1": [
                "#define QT_FEATURE_ohaudio -1",
                "#define QT_FEATURE_pipewire_symbolloader -1",
            ],
        },
    },
    "qtquick3d": {
        "add": {
            "hdrs:tools/lightmapviewer/lightmapviewerhelpers.h": [
                "tools/lightmapviewer/lightmapmesh.h",
            ],
            "tools/lightmapviewer/LightmapViewer.qml": [
                "tools/lightmapviewer/ArcballController.qml",
                "tools/lightmapviewer/ImageViewer.qml",
                "tools/lightmapviewer/MeshViewer.qml",
                "tools/lightmapviewer/OriginGizmo.qml",
                "tools/lightmapviewer/SceneMetadataView.qml",
            ],
            "moc_hdrs:tools/lightmapviewer/lightmapfile.h": [
                "tools/lightmapviewer/lightmapmesh.h",
            ],
            "src/helpers/proceduralmesh.cpp": [
                "src/helpers/qquick3dquadtextureprovider.cpp",
            ],
            "src/helpers/proceduralmesh_p.h": [
                "src/helpers/qquick3dquadtextureprovider_p.h",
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
            # moc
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
            "src/quick3d/qquick3dtexturedata.cpp": [
                "src/quick3d/qquick3dskymaterial.cpp",
            ],
            "src/quick3d/qquick3dtexturedata.h": [
                "src/quick3d/qquick3dskymaterial_p.h",
            ],
            "src/quick3dparticles/qquick3dparticlelineparticle.cpp": [
                "src/quick3dparticles/qquick3dparticlesceneshape.cpp",
            ],
            "src/quick3dparticles/qquick3dparticlelineparticle_p.h": [
                "src/quick3dparticles/qquick3dparticlesceneshape_p.h",
            ],
            "src/runtimerender/graphobjects/qssgrenderroot.cpp": [
                "src/runtimerender/graphobjects/qssgrenderskymaterial.cpp",
                "src/runtimerender/graphobjects/qssgrenderuserpass.cpp",
            ],
            "src/runtimerender/qssgdebugdrawsystem.cpp": [
                "src/runtimerender/qssguserrenderpassmanager.cpp",
            ],
            "src/runtimerender/qssgrenderreflectionmap.cpp": [
                "src/runtimerender/qssgrendermotionvectormap.cpp",
                "src/runtimerender/qssgrenderskymaterialmanager.cpp",
            ],
            "src/runtimerender/qssgruntimerenderlogging.cpp": [
                "src/runtimerender/qssgrendershadertokenizer.cpp",
            ],
            "tools/lightmapviewer/lightmapviewerhelpers.cpp": [
                "tools/lightmapviewer/lightmapmesh.cpp",
            ],
        },
        "remove": [
            "src/3rdparty/meshoptimizer/src/overdrawanalyzer.cpp",
            "src/3rdparty/meshoptimizer/src/vcacheanalyzer.cpp",
            "src/3rdparty/meshoptimizer/src/vfetchanalyzer.cpp",
            # The material editor no longer has its preview server
            "tools/materialeditor/message.cpp",
            "tools/materialeditor/resourceclient.cpp",
            "tools/materialeditor/resourceclient.h",
            "tools/materialeditor/resourceserver.cpp",
            "tools/materialeditor/resourceserver.h",
        ],
        "replace": {
            # Qt 6.12 generates the particle shaders at runtime (res/effectlib/particles.glsllib)
            "in _PARTICLE_SHADER_TARGETS": "in []",
            '["tools/lightmapviewer/grid.png"]': '["tools/lightmapviewer/grid.png", "tools/lightmapviewer/mesh.frag", "tools/lightmapviewer/mesh.vert"]',
        },
    },
    "qtquick3dphysics": {
        "add": {
            "src/quick3dphysics/physxnode/qabstractphysxnode.cpp": [
                "src/quick3dphysics/joints/qdistancejoint.cpp",
                "src/quick3dphysics/joints/qfixedjoint.cpp",
                "src/quick3dphysics/joints/qjoint.cpp",
                "src/quick3dphysics/joints/qprismaticjoint.cpp",
                "src/quick3dphysics/joints/qrevolutejoint.cpp",
                "src/quick3dphysics/joints/qsphericaljoint.cpp",
            ],
            # moc
            "src/quick3dphysics/qphysicsworld_p.h": [
                "src/quick3dphysics/joints/qdistancejoint_p.h",
                "src/quick3dphysics/joints/qfixedjoint_p.h",
                "src/quick3dphysics/joints/qjoint_p.h",
                "src/quick3dphysics/joints/qprismaticjoint_p.h",
                "src/quick3dphysics/joints/qrevolutejoint_p.h",
                "src/quick3dphysics/joints/qsphericaljoint_p.h",
                "src/quick3dphysics/physxnode/qabstractphysxnode_p.h",
                "src/quick3dphysics/physxnode/qphysxactorbody_p.h",
            ],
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
            "src/svg/qsvgstyle.cpp": [
                "src/svg/qsvgpaintserver.cpp",
            ],
        },
        "remove": [
            "src/svg/qsvgutils.cpp",
        ],
        "rename": {
            "src/svg/qsvgtinydocument.cpp": "src/svg/qsvgdocument.cpp",
        },
    },
    "qttools": {
        "add": {
            # Headers of the new sources (by target: uitools, designer_lib, designer_app_lib, linguist_app_lib)
            "hdrs::uitools_sync_headers": [
                "src/designer/src/lib/uilib/objectutils_p.h",
            ],
            "hdrs:src/shared/deviceskin/deviceskin_p.h": [
                "src/designer/src/lib/shared/menuactionlineedit_p.h",
                "src/designer/src/lib/uilib/objectutils_p.h",
            ],
            "moc_hdrs:src/designer/src/lib/extension/qextensionmanager.h": [
                "src/designer/src/lib/shared/menuactionlineedit_p.h",
            ],
            "src/designer/src/designer/designer_enums.h": [
                "src/shared/helpclient/helpclient.h",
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
            "srcs:src/uitools/quiloader.cpp": [
                "src/designer/src/lib/uilib/objectutils.cpp",
            ],
            # Designer and Linguist share the help client since Qt 6.12
            "src/designer/src/designer": [
                "src/shared/helpclient",
            ],
            "src/designer/src/designer/assistantclient.cpp": [
                "src/shared/helpclient/helpclient.cpp",
            ],
            "src/designer/src/lib/shared/zoomwidget.cpp": [
                "src/designer/src/lib/uilib/objectutils.cpp",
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
        # Headers of src/linguist/shared that moved into the libraries of linguist.bazel
        "remove": [
            # Replaced by src/designer/src/lib/uilib/objectutils.cpp
            "src/designer/src/lib/uilib/widgets.table",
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
        "replace": {
            # litehtml uses exceptions since Qt 6.12 (src/assistant/qlitehtml/src/CMakeLists.txt)
            '"-fno-exceptions",': '"-fexceptions",',
        },
    },
    "qtvirtualkeyboard": {
        "lines": {
            # settings.cpp moved from the settings plugin into the virtualkeyboard library
            '"QT_VIRTUALKEYBOARD_DESKTOP",': [
                '        "QT_VIRTUALKEYBOARD_DEFAULT_LAYOUTS_DIR=\\\\\\"qrc:/qt-project.org/imports/QtQuick/VirtualKeyboard/Layouts\\\\\\"",',
            ],
        },
        # The headers of the input method plugins are no longer private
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
            # moc
            "src/webview/qwebviewplugin_p.h": [
                "src/webview/qwebview.h",
                "src/webview/qwebviewloadinginfo.h",
                "src/webview/qwebviewsettings.h",
            ],
        },
        # QAbstractWebView is gone, QWebViewLoadRequest became QWebViewLoadingInfo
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
                "typesystemparser_checks.cpp",
            ],
        },
        "replace": {
            # Upstream's CMake passes LLVM_VERSION (the major version of libclang)
            'local_defines = ["QT_LEAN_HEADERS=1"],': 'local_defines = ["LLVM_VERSION=LLVM_VERSION_MAJOR", "QT_LEAN_HEADERS=1"],\n    cxxopts = ["-include", "llvm/Config/llvm-config.h"],',
            # PYTHON_LIMITED_API is Python 3.10 since PySide 6.12
            "Py_LIMITED_API=0x03090000": "Py_LIMITED_API=0x030a0000",
        },
        "remap": {
            "sources/shiboken6/ApiExtractor": "sources/shiboken6_generator/ApiExtractor",
            "sources/shiboken6/generator": "sources/shiboken6_generator/generator",
            "sources/shiboken6/shiboken_tool.py": "sources/shiboken6_generator/shiboken_tool.py",
        },
    },
}
