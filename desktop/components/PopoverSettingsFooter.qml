import QtQuick

Column {
    id: footer

    required property var host
    required property var panel
    required property var pp
    required property string label
    required property string settingsPage
    property bool showDivider: true
    property real topGap: 5
    property string fontFamily: host.fontForWeight(Font.Normal, pp ? pp.fam : "")

    width: parent ? parent.width : 294
    spacing: 0

    Item { visible: footer.showDivider; width: 1; height: footer.topGap }
    Rectangle { visible: footer.showDivider; x: 8; width: footer.width - 16; height: 1; color: footer.pp ? footer.pp.sep : "transparent" }
    Item { width: 1; height: 4 }

    Item {
        width: footer.width
        height: 28

        Rectangle { anchors.fill: parent; radius: 10; color: footer.pp ? footer.pp.hover : "transparent"; visible: mouse.containsMouse }

        Text {
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            text: footer.label
            color: footer.pp ? footer.pp.fg : "white"
            font.family: footer.fontFamily
            font.pixelSize: 13
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: {
                footer.panel.pop = "";
                footer.host.openSettings(footer.settingsPage);
            }
        }
    }
}
