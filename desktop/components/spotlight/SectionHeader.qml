import QtQuick

Item {
    id: hdr

    required property string title
    property real textX: 2
    property color fgColor: "white"
    property color sepColor: "transparent"
    property string fontFamily: ""

    x: 16
    width: parent.width - 32
    height: 28

    Text {
        x: hdr.textX
        anchors.verticalCenter: parent.verticalCenter
        text: hdr.title
        color: hdr.fgColor
        font.family: hdr.fontFamily
        font.pixelSize: 12
        font.weight: Font.DemiBold
    }

    Rectangle {
        x: 0
        y: parent.height - 1
        width: parent.width
        height: 1
        color: hdr.sepColor
    }
}
