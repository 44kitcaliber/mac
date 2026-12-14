import QtQuick
import UI

Rectangle {
    id: fp

    required property string label
    property bool active: false
    property bool toggleable: true
    property bool darkMode: false
    property bool reduceMotion: false
    property color fgColor: "white"
    property string fontFamily: ""

    signal triggered

    height: 26
    width: fpTxt.implicitWidth + 24
    radius: height / 2
    color: darkMode
        ? Qt.rgba(1, 1, 1, toggleable ? (active ? 0.20 : (fpMa.containsMouse ? 0.14 : 0.08)) : (fpMa.containsMouse ? 0.18 : 0.10))
        : Qt.rgba(0, 0, 0, toggleable ? (active ? 0.13 : (fpMa.containsMouse ? 0.09 : 0.05)) : (fpMa.containsMouse ? 0.12 : 0.06))
    border.width: 1
    border.color: darkMode
        ? Qt.rgba(1, 1, 1, toggleable ? (active ? 0.14 : 0.06) : 0.08)
        : Qt.rgba(0, 0, 0, toggleable ? (active ? 0.08 : 0.04) : 0.05)

    Behavior on color {
        ColorAnimation {
            duration: fp.reduceMotion ? 0 : Theme.fast
        }
    }

    Text {
        id: fpTxt
        anchors.centerIn: parent
        text: fp.label
        color: fp.fgColor
        font.family: fp.fontFamily
        font.pixelSize: 12
        font.weight: fp.active ? Font.Medium : Font.Normal
    }

    MouseArea {
        id: fpMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: fp.triggered()
    }
}
