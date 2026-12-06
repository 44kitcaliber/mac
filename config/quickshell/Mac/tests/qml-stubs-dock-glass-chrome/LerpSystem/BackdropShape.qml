import QtQuick
// Records what DockGlassChrome hands the real LerpSystem.BackdropShape (set_material / set_lens).
Item {
    readonly property bool available: true
    property bool active: false
    property real radius: 0
    property real tint: -1
    property color tintColor: "transparent"
    property real saturation: -1
    property real rim: -1
    property real grain: -1
    property real bezel: -1
    property real blur: -1
    property real thickness: -1
    property real dispersion: -1
    property string profile: "inherit"
}
