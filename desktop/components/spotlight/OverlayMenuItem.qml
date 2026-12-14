import QtQuick
import ".."

Item {
    id: omi

    required property string label
    property bool checked: false
    property real checkX: 8
    property real textX: 28
    property bool destructive: false
    property bool armed: false
    property color accentColor: "#007AFF"
    property color fgColor: "white"
    property string fontFamily: ""

    signal triggered

    width: parent.width
    height: 28

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: omi.armed ? "#FF453A" : omi.accentColor
        opacity: omiMa.containsMouse ? 1 : 0
    }

    BarGlyph {
        visible: omi.checked
        x: omi.checkX
        anchors.verticalCenter: parent.verticalCenter
        width: 14
        height: 14
        kind: "check"
        color: omiMa.containsMouse ? "white" : omi.fgColor
    }

    Text {
        x: omi.textX
        anchors.verticalCenter: parent.verticalCenter
        text: omi.label
        color: omiMa.containsMouse ? "white" : (omi.destructive ? "#FF453A" : omi.fgColor)
        font.family: omi.fontFamily
        font.pixelSize: 13
    }

    MouseArea {
        id: omiMa
        anchors.fill: parent
        hoverEnabled: true
        onClicked: omi.triggered()
    }
}
