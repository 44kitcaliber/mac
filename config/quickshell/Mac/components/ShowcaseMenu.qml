import QtQuick
import UI
import LerpCore

// One menu on the Help search's "show me" path: the real app menu (level 0 drops from its bar
// title, deeper levels cascade from the marked row), opened in front of the Help menu without
// taking keyboard focus.
// The marked row is the next menu on the path or the target item; it shows Tahoe's grey
// "inactive menu" pill. Clicking the target performs it.
MenuPopoverBase {
    id: root

    required property var barPal
    required property int level
    property var parentMenu: null
    // Path entry for this level (an AppMenuItem with children) and the child to mark.
    property var menuItem: null
    property var markItem: null
    property bool isTarget: false
    property real titleX: 0

    signal targetActivated()

    takesFocus: false
    shown: !!menuItem && rows.length > 0
    readonly property string normalFont: host.fontForWeight(Font.Normal, barPal.fam)
    readonly property var rows: menuItem ? menuItem.children : []
    readonly property int markIndex: {
        for (var i = 0; i < rows.length; i++) if (rows[i] === markItem) return i;
        return -1;
    }
    readonly property bool hasLead: {
        for (var i = 0; i < rows.length; i++) if (rows[i].visible && rows[i].toggleType !== "none") return true;
        return false;
    }
    readonly property real naturalRowWidth: {
        var w = 0;
        for (var i = 0; i < rowRepeater.count; i++) {
            var r = rowRepeater.itemAt(i);
            if (r && r.visible) w = Math.max(w, r.naturalWidth);
        }
        return w;
    }
    readonly property real popBottom: host.barH + host.popRoom - 10
    readonly property real s: host.barPopupScale
    // Marked row in panel coordinates (for the next level and the pointer).
    readonly property var markRow: markIndex >= 0 ? rowRepeater.itemAt(markIndex) : null
    readonly property real markY: {
        void y; void flick.contentY; void menuCol.height;
        return markRow ? markRow.mapToItem(panel, 0, 0).y : y;
    }
    readonly property real markMidY: markY + 12 * s

    width: Math.max(232, Math.min(420, Math.ceil(naturalRowWidth) + 10))
    anchorX: {
        if (!parentMenu) return titleX;
        var w = width * s;
        var x = parentMenu.x + parentMenu.width * s - 4 * s;
        if (x + w > panel.width - 6) x = parentMenu.x - w + 4 * s;
        return x;
    }
    y: !parentMenu ? host.barH + 1
        : Math.max(host.barH + 1, Math.min(parentMenu.markY - 5 * s, popBottom - (menuCol.height + 10) * s))
    height: Math.min(menuCol.height + 10, (popBottom - y) / s)
    glassTint: host.panelDarkMode ? Math.max(host.glassOpacity, 0.55) : host.glassOpacity
    rowCount: rows.length

    onMenuItemChanged: if (menuItem) menuItem.aboutToShow()
    // Keep the marked row in view in long menus.
    onMarkIndexChanged: Qt.callLater(scrollToMark)
    onShownChanged: if (shown) Qt.callLater(scrollToMark)
    function scrollToMark() {
        var r = markRow;
        if (!r || flick.contentHeight <= flick.height) return;
        var top = r.y, bottom = r.y + r.height;
        if (top < flick.contentY) flick.contentY = top;
        else if (bottom > flick.contentY + flick.height) flick.contentY = bottom - flick.height;
    }

    // These menus open over the Help menu on the bar's one layer surface, so their glass cannot
    // blur the Help menu below: a near-opaque backing stands in for the blur.
    Rectangle {
        anchors.fill: parent
        radius: 12
        color: root.host.panelDarkMode ? Qt.rgba(0.11, 0.11, 0.12, 0.92) : Qt.rgba(0.95, 0.95, 0.96, 0.92)
    }

    // The path menus are shown, not used: swallow pointer input except on the target row.
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.AllButtons
    }

    Flickable {
        id: flick
        anchors { fill: parent; margins: 5 }
        clip: contentHeight > height
        interactive: false
        contentWidth: width
        contentHeight: menuCol.height
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: menuCol
            width: flick.width

            Repeater {
                id: rowRepeater
                model: root.rows
                delegate: MenuRow {
                    id: it
                    required property var modelData
                    required property int index
                    readonly property bool marked: root.markIndex === it.index
                    host: root.host
                    barPal: root.barPal
                    fontFamily: root.normalFont
                    width: menuCol.width
                    visible: modelData.visible
                    enabled: false
                    separator: modelData.separator
                    off: !modelData.enabled
                    selected: marked
                    inactive: marked
                    lead: root.hasLead
                    submenu: modelData.hasChildren
                    mark: modelData.toggleType === "none" || modelData.toggleState === 0 ? ""
                        : (modelData.toggleState < 0 ? "mixed" : (modelData.toggleType === "radio" ? "radio" : "check"))
                    label: modelData.label
                    shortcut: modelData.shortcut
                    Accessible.role: Accessible.MenuItem
                    Accessible.name: it.separator ? "" : it.modelData.label
                }
            }
        }
        MouseArea {
            readonly property var r: root.markRow
            visible: !!r && root.isTarget && !!root.markItem && root.markItem.enabled
            x: 0
            y: r ? r.y : 0
            width: menuCol.width
            height: r ? r.height : 0
            onClicked: root.targetActivated()
        }
    }
}
