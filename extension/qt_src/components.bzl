"""Qt components that `qt.compile` can build, and the components each one depends on."""

# Component -> the components it depends on (directly)
COMPONENTS = {
    "pyside6": [
        "qt3d",
        "qtbase",
        "qtcharts",
        "qtconnectivity",
        "qtdatavis3d",
        "qtdeclarative",
        "qtgraphs",
        "qthttpserver",
        "qtlocation",
        "qtmultimedia",
        "qtnetworkauth",
        "qtpositioning",
        "qtquick3d",
        "qtremoteobjects",
        "qtscxml",
        "qtsensors",
        "qtserialbus",
        "qtserialport",
        "qtspeech",
        "qtsvg",
        "qttools",
        "qtwebchannel",
        "qtwebsockets",
        "shiboken6",
    ],
    "qt3d": [
        "qtbase",
        "qtdeclarative",
        "qtshadertools",
    ],
    "qt5compat": [
        "qtbase",
        "qtdeclarative",
        "qtshadertools",
    ],
    "qtbase": [],
    "qtcharts": [
        "qtbase",
        "qtdeclarative",
    ],
    "qtcoap": [
        "qtbase",
    ],
    "qtconnectivity": [
        "qtbase",
    ],
    "qtdatavis3d": [
        "qtbase",
        "qtdeclarative",
    ],
    "qtdeclarative": [
        "qtbase",
        "qtlanguageserver",
        "qtshadertools",
        "qtsvg",
    ],
    "qtgraphs": [
        "qtbase",
        "qtdeclarative",
        "qtquick3d",
        "qtshadertools",
    ],
    "qtgrpc": [
        "qtbase",
        "qtdeclarative",
    ],
    "qthttpserver": [
        "qtbase",
        "qtwebsockets",
    ],
    "qtimageformats": [
        "qtbase",
    ],
    "qtlanguageserver": [
        "qtbase",
    ],
    "qtlocation": [
        "qtbase",
        "qtdeclarative",
        "qtpositioning",
    ],
    "qtlottie": [
        "qtbase",
        "qtdeclarative",
        "qtsvg",
    ],
    "qtmqtt": [
        "qtbase",
        "qtwebsockets",
    ],
    "qtmultimedia": [
        "qtbase",
        "qtdeclarative",
        "qtquick3d",
        "qtshadertools",
    ],
    "qtnetworkauth": [
        "qtbase",
    ],
    "qtopcua": [
        "qtbase",
        "qtdeclarative",
    ],
    "qtpositioning": [
        "qtbase",
        "qtdeclarative",
        "qtserialport",
    ],
    "qtquick3d": [
        "qtbase",
        "qtdeclarative",
        "qtquicktimeline",
        "qtshadertools",
    ],
    "qtquick3dphysics": [
        "qtbase",
        "qtdeclarative",
        "qtquick3d",
        "qtshadertools",
    ],
    "qtquicktimeline": [
        "qtbase",
        "qtdeclarative",
    ],
    "qtremoteobjects": [
        "qtbase",
        "qtdeclarative",
    ],
    "qtscxml": [
        "qtbase",
        "qtdeclarative",
    ],
    "qtsensors": [
        "qtbase",
        "qtdeclarative",
    ],
    "qtserialbus": [
        "qtbase",
        "qtserialport",
    ],
    "qtserialport": [
        "qtbase",
    ],
    "qtshadertools": [
        "qtbase",
    ],
    "qtspeech": [
        "qtbase",
        "qtdeclarative",
        "qtmultimedia",
    ],
    "qtsvg": [
        "qtbase",
    ],
    "qttools": [
        "qtbase",
        "qtdeclarative",
    ],
    "qttranslations": [
        "qttools",
    ],
    "qtvirtualkeyboard": [
        "qtbase",
        "qtdeclarative",
        "qtsvg",
    ],
    "qtwayland": [
        "qtbase",
        "qtdeclarative",
        "qtsvg",
    ],
    "qtwebchannel": [
        "qtbase",
        "qtdeclarative",
    ],
    "qtwebsockets": [
        "qtbase",
        "qtdeclarative",
    ],
    "qtwebview": [
        "qtbase",
        "qtdeclarative",
    ],
    "shiboken6": [
        "qtbase",
    ],
}
