import QtQuick
import UI
import Lerp.Core
import "HelpSearch.js" as HelpSearch

// One menu on the Help search's "show me" path: the real app menu (level 0 drops from its bar
// title, deeper levels cascade from the marked row), opened behind the Help menu without taking
// keyboard focus, and moved aside (without covering the previous menu) when the Help menu would
// cover its marked row.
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
    // Panel rect { x, y, w, h } of the Help menu, which stays in front of these menus.
    property var avoid: null

    signal targetActivated()

    takesFocus: false
    fadeOut: false
    // Shown only once its rows are laid out. aboutToShow() makes DBusMenu apps (Electron) refill
    // the children, which can leave the menu briefly empty: hold the last geometry for that gap
    // instead of flashing (or fading out) a 10 px tall, rowless menu.
    readonly property bool hasContent: rows.length > 0 && menuCol.height > 0
    property real heldHeight: 0
    property real heldRowWidth: 0
    property var graceItem: null
    onHasContentChanged: if (!hasContent && menuItem && heldHeight > 0) { graceItem = menuItem; refillGrace.restart(); }
    Timer { id: refillGrace; interval: 150 }
    shown: !!menuItem && (hasContent || (refillGrace.running && graceItem === menuItem))
    readonly property real menuHeight: hasContent ? menuCol.height : heldHeight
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

    onNaturalRowWidthChanged: if (hasContent && naturalRowWidth > 0) heldRowWidth = naturalRowWidth
    Connections {
        target: menuCol
        function onHeightChanged() { if (root.hasContent) root.heldHeight = menuCol.height; }
    }
    width: Math.max(232, Math.min(420, Math.ceil(hasContent ? naturalRowWidth : heldRowWidth) + 10))
    // Where it would normally open (bar title, or a cascade off the parent's marked row), unless
    // that puts the marked row under the Help menu: then the other cascade side, or beside Help.
    anchorX: {
        var w = width * s, c = [];
        if (!parentMenu) c.push(titleX);
        else {
            var r = parentMenu.x + parentMenu.width * s - 4 * s, l = parentMenu.x - w + 4 * s;
            if (r + w > panel.width - 6) c.push(l, r);
            else c.push(r, l);
        }
        var a = avoid;
        if (!a) return c[0];
        c.push(a.x - w - 4, a.x + a.w + 4);
        var ps = [];
        for (var m = parentMenu; m; m = m.parentMenu) ps.push({ x: m.x, y: m.y, w: m.width * s, h: m.height * s });
        return HelpSearch.placeMenu(c, w, markY, markY + 24 * s, a, panel.width, ps, y, y + height * s);
    }
    y: !parentMenu ? host.barH + 1
        : Math.max(host.barH + 1, Math.min(parentMenu.markY - 5 * s, popBottom - (menuHeight + 10) * s))
    height: Math.min(menuHeight + 10, (popBottom - y) / s)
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
