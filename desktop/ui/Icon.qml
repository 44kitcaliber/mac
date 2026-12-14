import QtQuick
import QtQuick.Window
import Quickshell

Item {
    id: root

    property string name: ""
    property string source: ""

    readonly property string resolved: source || (name ? Quickshell.iconPath(name, true) : "")
    readonly property real dpr: Window.window && Window.window.devicePixelRatio > 0 ? Window.window.devicePixelRatio : 1

    implicitWidth: 16
    implicitHeight: 16
    width: implicitWidth
    height: implicitHeight

    Accessible.ignored: true

    Image {
        anchors.fill: parent
        source: root.resolved
        // Decode at physical pixels so the icon stays sharp on scaled displays.
        sourceSize.width: Math.max(1, Math.ceil(root.width * root.dpr))
        sourceSize.height: Math.max(1, Math.ceil(root.height * root.dpr))
        fillMode: Image.PreserveAspectFit
        smooth: true
        Accessible.ignored: true
    }
}
