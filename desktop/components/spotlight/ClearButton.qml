import QtQuick
import UI
import ".."

Item {
    id: cb

    property bool shown: false
    property bool popScale: false
    property bool darkMode: false
    property bool reduceMotion: false
    property color fgColor: "white"

    signal triggered

    width: 22
    height: 22
    opacity: shown ? 1 : 0
    visible: opacity > 0
    scale: popScale ? (0.8 + 0.2 * opacity) : 1

    Behavior on opacity {
        NumberAnimation {
            duration: cb.reduceMotion ? 0 : Theme.fast
            easing.type: Easing.OutCubic
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 11
        color: cb.darkMode
            ? Qt.rgba(1, 1, 1, cbMa.containsMouse ? 0.24 : 0.14)
            : Qt.rgba(0, 0, 0, cbMa.containsMouse ? 0.16 : 0.09)
        Behavior on color {
            ColorAnimation {
                duration: cb.reduceMotion ? 0 : Theme.fast
            }
        }
    }

    BarGlyph {
        anchors.centerIn: parent
        width: 14
        height: 14
        kind: "close"
        color: cb.fgColor
    }

    MouseArea {
        id: cbMa
        anchors.fill: parent
        hoverEnabled: true
        onClicked: cb.triggered()
    }
}
