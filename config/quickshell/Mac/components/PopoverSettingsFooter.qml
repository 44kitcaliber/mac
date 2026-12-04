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
    readonly property bool isDark: pp ? pp.dark : (host ? host.panelDarkMode : true)
    readonly property color sepCol: isDark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.08)
    readonly property color hoverCol: isDark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.075)
    readonly property color labelCol: isDark ? Qt.rgba(1, 1, 1, 0.90) : Qt.rgba(0, 0, 0, 0.85)

    width: parent ? parent.width : 296
    spacing: 0

    Item { visible: footer.showDivider; width: 1; height: footer.topGap }
    Rectangle { visible: footer.showDivider; x: 9; width: footer.width - 18; height: 1; color: footer.sepCol }
    Item { width: 1; height: 4 }

    Item {
        width: footer.width
        height: 24

        Rectangle { anchors.fill: parent; radius: 8; color: footer.hoverCol; visible: mouse.containsMouse }

        Text {
            x: 9
            anchors.verticalCenter: parent.verticalCenter
            text: footer.label
            color: footer.labelCol
            font.family: footer.fontFamily
            font.pixelSize: 13
            font.weight: Font.Normal
            renderType: Text.NativeRendering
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
