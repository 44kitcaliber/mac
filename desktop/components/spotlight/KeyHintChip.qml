import QtQuick

Rectangle {
    id: chip

    required property string label
    property bool inverted: false
    property bool darkMode: false
    property color fgColor: "white"
    property string fontFamily: ""

    height: 22
    width: hintTxt.implicitWidth + 16
    radius: 6
    color: inverted
        ? Qt.rgba(1, 1, 1, 0.22)
        : (darkMode ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.06))

    Text {
        id: hintTxt
        anchors.centerIn: parent
        text: chip.label
        color: chip.inverted ? "white" : chip.fgColor
        font.family: chip.fontFamily
        font.pixelSize: 11
    }
}
