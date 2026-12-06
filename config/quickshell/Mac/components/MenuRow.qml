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
    // Selected while the pointer or keyboard is in this row's open submenu: Tahoe's grey pill.
    property bool inactive: false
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
    // A DesktopGlyph kind (desktop context menu icons), drawn in the same 15 px column as glyph.
    property string desktopGlyph: ""
    // "check", "radio", "mixed" or "" for no mark.
    property string mark: ""
    // Tahoe inset (bar.menuLabelInset): label, mark and icon start 9 px inside the highlight;
    // Lerp keeps a 16 px label and its marks at 4-5 px. Rows with a lead column keep the label at 32.
    readonly property bool tahoeInset: host.menuLabelInset !== "lerp"
    readonly property bool hot: !separator && !off && (rowMa.containsMouse || selected)
    readonly property bool dark: host.panelDarkMode
    readonly property color labelCol: dark ? Qt.rgba(1, 1, 1, 0.90) : Qt.rgba(0, 0, 0, 0.85)
    readonly property color iconCol: dark ? Qt.rgba(1, 1, 1, 0.96) : Qt.rgba(0, 0, 0, 0.88)
    readonly property color tertiaryCol: dark ? Qt.rgba(1, 1, 1, 0.34) : Qt.rgba(0, 0, 0, 0.34)
    // Tahoe hover pill (measured): opaque accent; the default blue is a darker blue in dark mode.
    readonly property bool defaultAccent: String(host.accent).toLowerCase() === "#0a84ff"
    readonly property color hoverFill: defaultAccent
        ? (dark ? Qt.rgba(0.090, 0.414, 0.901, 1) : Qt.rgba(0.039, 0.510, 1.0, 1))
        : Qt.rgba(host.accent.r, host.accent.g, host.accent.b, 1)
    readonly property bool accentHot: hot && !inactive
    readonly property color textCol: accentHot ? "#FFFFFF" : (off ? tertiaryCol : labelCol)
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
        color: row.danger ? "#FF453A"
            : (row.inactive ? (row.dark ? Qt.rgba(0.157, 0.157, 0.157, 0.60) : Qt.rgba(0.965, 0.965, 0.965, 0.60)) : row.hoverFill)
        border.width: row.focusRing && !row.inactive ? 1.5 : 0
        border.color: Qt.rgba(1, 1, 1, 0.75)
        // Grey pill overlay: white 10% (dark) or black 10% (light).
        Rectangle {
            visible: row.inactive && !row.danger
            anchors.fill: parent
            radius: parent.radius
            color: row.dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.10)
        }
    }
    BarGlyph {
        visible: !row.separator && row.glyph !== ""
        x: 9
        anchors.verticalCenter: parent.verticalCenter
        width: 15; height: 15
        kind: row.glyph === "moon" ? "m_sleep" : (row.glyph === "gear" ? "m_settings" : row.glyph)
        color: row.accentHot ? "#FFFFFF" : (row.off ? row.tertiaryCol : row.iconCol)
    }
    DesktopGlyph {
        visible: !row.separator && row.desktopGlyph !== "" && row.glyph === ""
        x: 9
        anchors.verticalCenter: parent.verticalCenter
        width: 15; height: 15
        kind: visible ? row.desktopGlyph : ""
        color: row.accentHot ? "#FFFFFF" : (row.off ? row.tertiaryCol : row.iconCol)
    }
    Text {
        visible: !row.separator && row.mark !== ""
        // Tahoe: centred in the 15 px icon column at x 9, so marks and icons line up.
        x: row.tahoeInset ? 9 : (row.mark === "radio" ? 5 : 4)
        width: row.tahoeInset ? 15 : implicitWidth
        horizontalAlignment: row.tahoeInset ? Text.AlignHCenter : Text.AlignLeft
        anchors.verticalCenter: parent.verticalCenter
        text: row.mark === "radio" ? "●" : (row.mark === "mixed" ? "–" : "✓")
        color: row.accentHot ? "#FFFFFF" : (row.off ? row.tertiaryCol : row.labelCol)
        font.family: row.fontFamily
        font.pixelSize: row.mark === "radio" ? 8 : 13
        renderType: Text.NativeRendering
    }
    Text {
        id: labelText
        visible: !row.separator
        x: row.lead ? 32 : (row.tahoeInset ? 9 : 16)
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
        color: row.accentHot ? Qt.rgba(1, 1, 1, 0.85) : row.tertiaryCol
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
        color: row.accentHot ? "#FFFFFF" : (row.off ? row.tertiaryCol : row.labelCol)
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
