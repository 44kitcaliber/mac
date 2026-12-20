import QtQuick
import UI

// One Help-search result (macOS Tahoe SCTTableRowView): 24 pt row, radius-4 accent highlight,
// the duotone "menu item" glyph at 19x14 and "Parent > Item" in the menu font.
Item {
    id: row

    required property var host
    required property string fontFamily
    property string title: ""
    property bool selected: false
    property bool off: false
    readonly property bool dark: host.panelDarkMode
    // bar.menuLabelInset: Tahoe's measured cell (icon at 8, title at 30) or shifted to Lerp's 16 px.
    readonly property real inset: host.menuLabelInset === "lerp" ? 16 : 9
    readonly property bool defaultAccent: String(host.accent).toLowerCase() === "#0a84ff"
    readonly property color hoverFill: defaultAccent
        ? (dark ? Qt.rgba(0.090, 0.414, 0.901, 1) : Qt.rgba(0.039, 0.510, 1.0, 1))
        : Qt.rgba(host.accent.r, host.accent.g, host.accent.b, 1)
    // controlAccentColor for the glyph's bar; secondaryLabelColor for its frame and lines.
    readonly property color glyphAccent: defaultAccent ? Qt.rgba(0, 0.478, 1, 1) : host.accent
    readonly property color glyphSecondary: dark ? Qt.rgba(1, 1, 1, 0.55) : Qt.rgba(0, 0, 0, 0.50)
    readonly property color labelCol: dark ? Qt.rgba(1, 1, 1, 0.90) : Qt.rgba(0, 0, 0, 0.85)
    readonly property color tertiaryCol: dark ? Qt.rgba(1, 1, 1, 0.34) : Qt.rgba(0, 0, 0, 0.34)

    signal hoverEntered()
    signal clicked()

    height: 24
    Accessible.role: Accessible.MenuItem
    Accessible.name: title
    Accessible.focusable: true
    Accessible.focused: selected
    Accessible.onPressAction: row.clicked()

    Rectangle {
        visible: row.selected
        anchors.fill: parent
        radius: 4
        color: row.hoverFill
    }
    WGlyph {
        x: row.inset - 1
        anchors.verticalCenter: parent.verticalCenter
        width: 19; height: 14
        kind: "menuitem"
        color: row.selected ? "#FFFFFF" : row.glyphSecondary
        accentColor: row.selected ? "#FFFFFF" : row.glyphAccent
    }
    Text {
        x: row.inset + 21
        width: parent.width - x - 12
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideMiddle
        text: row.title
        color: row.selected ? "#FFFFFF" : (row.off ? row.tertiaryCol : row.labelCol)
        font.family: row.fontFamily
        font.pixelSize: 13
        renderType: Text.NativeRendering
    }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onEntered: row.hoverEntered()
        onPositionChanged: if (!row.selected) row.hoverEntered()
        onClicked: row.clicked()
    }
}
