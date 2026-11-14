import QtQuick
import UI

Item {
    id: dot
    property color swatchColor: "transparent"
    property bool active: false
    property real dotSize: 24
    property real glyphSize: 12
    property real activeBorderAlpha: 0.88
    signal clicked()
    signal hovered(bool entered)

    width: dotSize; height: dotSize

    Rectangle {
        anchors.fill: parent; radius: width / 2
        color: dot.swatchColor
        border.width: (dot.active || dotMa.containsMouse) ? 1.5 : 1
        border.color: (dot.active || dotMa.containsMouse)
            ? Qt.rgba(1, 1, 1, dot.activeBorderAlpha) : Qt.rgba(0, 0, 0, 0.22)
    }

    DesktopGlyph {
        visible: dot.active || dotMa.containsMouse
        anchors.centerIn: parent
        width: dot.glyphSize; height: width
        kind: dot.active ? "check" : "plus"
        color: "white"
    }

    MouseArea {
        id: dotMa
        anchors.fill: parent; hoverEnabled: true
        onEntered: dot.hovered(true)
        onExited: dot.hovered(false)
        onClicked: dot.clicked()
    }
}
