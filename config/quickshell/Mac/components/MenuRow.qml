import QtQuick
import UI

// One row of a bar dropdown (macOS Tahoe 26 geometry): 24px rows, 11px separators,
// accent hover pill, 13px label and right-aligned shortcut or submenu chevron.
// Shared by MenuPopover (system/app menus) and AppMenuPopover (the focused app's menus).
Item {
    id: row

    required property var host
    required property var barPal
    required property string fontFamily
    property bool separator: false
    property bool off: false
    property bool selected: false
    property bool focusRing: false
    property bool danger: false
    property bool lead: false
    property bool submenu: false
    property string label: ""
    property string shortcut: ""
    // App-menu mnemonic (index into label), underlined while keyboard-driven.
    property int mnemonicIndex: -1
    property bool showMnemonic: false
    readonly property bool mnemonicShown: showMnemonic && mnemonicIndex >= 0 && mnemonicIndex < label.length
    function escapeHtml(s) { return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;"); }
    property string glyph: ""
    // "check", "radio", "mixed" or "" for no mark.
    property string mark: ""
    readonly property bool hot: !separator && !off && (rowMa.containsMouse || selected)
    readonly property bool dark: host.panelDarkMode
    readonly property color labelCol: dark ? Qt.rgba(1, 1, 1, 0.90) : Qt.rgba(0, 0, 0, 0.85)
    readonly property color iconCol: dark ? Qt.rgba(1, 1, 1, 0.96) : Qt.rgba(0, 0, 0, 0.88)
    readonly property color tertiaryCol: dark ? Qt.rgba(1, 1, 1, 0.34) : Qt.rgba(0, 0, 0, 0.34)
    readonly property color hoverFill: Qt.rgba(host.accent.r, host.accent.g, host.accent.b, dark ? 0.85 : 0.88)
    readonly property color textCol: hot ? "#FFFFFF" : (off ? tertiaryCol : labelCol)
    // Width the row needs without eliding: lead, label, a gap, then the shortcut or chevron.
    readonly property real naturalWidth: separator ? 0
        : labelText.x + labelText.implicitWidth + 12
          + (sc.visible ? sc.implicitWidth + 24 : 0) + (chev.visible ? chev.implicitWidth + 16 : 0)

    signal hoverEntered()
    signal clicked()

    height: separator ? 11 : 24

    Rectangle {
        visible: row.separator
        y: 5
        x: 11; width: parent.width - 22; height: 1
        color: row.dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.10)
    }
    Rectangle {
        visible: row.hot
        anchors.fill: parent
        radius: 7
        color: row.danger ? "#FF453A" : row.hoverFill
        border.width: row.focusRing ? 1.5 : 0
        border.color: Qt.rgba(1, 1, 1, 0.75)
    }
    BarGlyph {
        visible: !row.separator && row.glyph !== ""
        x: 9
        anchors.verticalCenter: parent.verticalCenter
        width: 15; height: 15
        kind: row.glyph === "moon" ? "m_sleep" : (row.glyph === "gear" ? "m_settings" : row.glyph)
        color: row.hot ? "#FFFFFF" : (row.off ? row.tertiaryCol : row.iconCol)
    }
    Text {
        visible: !row.separator && row.mark !== ""
        x: row.mark === "radio" ? 5 : 4
        anchors.verticalCenter: parent.verticalCenter
        text: row.mark === "radio" ? "●" : (row.mark === "mixed" ? "–" : "✓")
        color: row.hot ? "#FFFFFF" : (row.off ? row.tertiaryCol : row.labelCol)
        font.family: row.fontFamily
        font.pixelSize: row.mark === "radio" ? 8 : 13
        renderType: Text.NativeRendering
    }
    Text {
        id: labelText
        visible: !row.separator
        x: row.lead ? 32 : 16
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - x - 12 - (sc.visible ? sc.implicitWidth + 10 : 0) - (chev.visible ? chev.implicitWidth + 8 : 0)
        elide: Text.ElideRight
        textFormat: row.mnemonicShown ? Text.StyledText : Text.PlainText
        text: row.mnemonicShown
            ? row.escapeHtml(row.label.slice(0, row.mnemonicIndex)) + "<u>" + row.escapeHtml(row.label.charAt(row.mnemonicIndex)) + "</u>" + row.escapeHtml(row.label.slice(row.mnemonicIndex + 1))
            : row.label
        color: row.textCol
        font.family: row.fontFamily
        font.pixelSize: 13
        font.weight: Font.Normal
        renderType: Text.NativeRendering
    }
    Text {
        id: sc
        visible: !row.separator && !row.submenu && row.shortcut !== ""
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: row.shortcut
        color: row.hot ? Qt.rgba(1, 1, 1, 0.85) : row.tertiaryCol
        font.family: row.fontFamily
        font.pixelSize: 13
        renderType: Text.NativeRendering
    }
    // Submenu chevron, as in TrayMenuPopover.
    Text {
        id: chev
        visible: !row.separator && row.submenu
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: "\u203A"
        color: row.hot ? "#FFFFFF" : (row.off ? row.tertiaryCol : row.labelCol)
        font.family: row.fontFamily
        font.pixelSize: 14
        renderType: Text.NativeRendering
    }
    MouseArea {
        id: rowMa
        anchors.fill: parent
        enabled: !row.separator && !row.off
        hoverEnabled: true
        onEntered: row.hoverEntered()
        onClicked: row.clicked()
    }
}
