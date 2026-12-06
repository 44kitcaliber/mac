import QtQuick
import UI
import LerpCore

// One level of the focused app's menu: level 0 drops from a bar title,
// higher levels cascade from the parent level's submenu row.
MenuPopoverBase {
    id: root

    required property var barPal
    required property int level
    property var parentLevel: null
    // Set by the next level while the pointer or keyboard is inside it; this level's
    // selected row then shows Tahoe's grey "inactive menu" pill instead of the accent.
    property bool submenuActive: false
    Binding {
        when: !!root.parentLevel
        target: root.parentLevel
        property: "submenuActive"
        value: root.shown && root.sel >= 0
        restoreMode: Binding.RestoreValue
    }

    readonly property string normalFont: host.fontForWeight(Font.Normal, barPal.fam)
    readonly property var cascade: level > 0 ? (panel.appSubmenus[level - 1] || null) : null
    readonly property var liveItem: level === 0 ? panel.appMenuTop : (cascade ? cascade.item : null)
    // Last shown menu and cascade position, kept so a closing popover fades out intact.
    property var menuItem: null
    property real cascadeX: 0
    property real cascadeY: 0
    readonly property var rows: menuItem ? menuItem.children : []
    readonly property bool hasLead: {
        for (var i = 0; i < rows.length; i++) if (rows[i].visible && rows[i].toggleType !== "none") return true;
        return false;
    }
    readonly property real popBottom: host.barH + host.popRoom - 10
    // Tahoe menus grow to fit their widest row (label + shortcut), from the shell
    // menus' 232px up to a cap; longer labels elide.
    readonly property real naturalRowWidth: {
        var w = 0;
        for (var i = 0; i < rowRepeater.count; i++) {
            var r = rowRepeater.itemAt(i);
            if (r && r.visible) w = Math.max(w, r.naturalWidth);
        }
        return w;
    }

    // Cascades wait for their rows, which lazily built submenus send after aboutToShow.
    shown: !!liveItem && (level === 0 || rows.length > 0)
    anchorX: level === 0 ? panel.menuDropX : cascadeX + 4
    width: Math.max(232, Math.min(420, Math.ceil(naturalRowWidth) + 10))
    y: level === 0 ? host.barH + 1
        : Math.max(host.barH + 1, Math.min(cascadeY, popBottom - (menuCol.height + 10) * host.barPopupScale))
    height: Math.min(menuCol.height + 10, (popBottom - y) / host.barPopupScale)
    glassTint: host.panelDarkMode ? Math.max(host.glassOpacity, 0.55) : host.glassOpacity
    rowCount: rows.length
    acceptsLetters: true
    readonly property bool showMnemonics: kbNav || altHeld || panel.menuKbMode
    rowValidFn: function (i) {
        var r = rows[i];
        return !!r && r.visible && !r.separator && r.enabled;
    }

    onLiveItemChanged: {
        if (!liveItem) {
            if (level === 0 && panel.isAppMenu) panel.pop = "";
            return;
        }
        menuItem = liveItem;
        if (cascade) {
            cascadeX = cascade.x;
            cascadeY = cascade.y;
        }
        flick.contentY = 0;
        kbNav = level > 0 ? (!!cascade && cascade.keys) : panel.menuKbMode;
        sel = level === 0 || kbNav ? firstValid() : -1;
        liveItem.aboutToShow();
    }
    onVisibleChanged: if (!visible && !liveItem) menuItem = null
    onActivated: idx => activate(idx)
    onRightPressed: {
        if (valid(sel) && rows[sel].hasChildren) openSubmenu(sel, true);
        else panel.stepMenu(1);
    }
    onLeftPressed: {
        if (level === 0) {
            panel.stepMenu(-1);
            return;
        }
        panel.closeAppSubmenus(level - 1);
        if (parentLevel) parentLevel.forceActiveFocus();
    }

    onLetterPressed: (ch, alt) => {
        if (!alt) {
            for (var i = 0; i < rows.length; i++) {
                var r = rows[i];
                if (!r || !r.visible || r.separator || !r.enabled || r.mnemonicIndex < 0) continue;
                if (r.label.charAt(r.mnemonicIndex).toLowerCase() !== ch) continue;
                sel = i;
                kbNav = true;
                activate(i);
                return;
            }
        }
        panel.mnemonicMenu(ch);
    }

    function openSubmenu(i, keys) {
        var row = rowRepeater.itemAt(i);
        var entry = rows[i];
        if (!row || !entry || !entry.hasChildren || !entry.enabled) return;
        var s = host.barPopupScale;
        var w = width * s;
        var x = root.mapToItem(panel, width, 0).x - 4 * s;
        if (x + w > panel.width - 6) x = root.x - w + 4 * s;
        panel.openAppSubmenu(level + 1, entry, x, row.mapToItem(panel, 0, 0).y - 5 * s, keys);
    }

    function hover(i) {
        sel = i;
        kbNav = false;
        var entry = rows[i];
        var open = panel.appSubmenus[level];
        if (entry && entry.hasChildren) {
            if (!open || open.item !== entry) openSubmenu(i, false);
        } else if (open) {
            panel.closeAppSubmenus(level);
            root.forceActiveFocus();
        }
    }

    function activate(i) {
        i = i === undefined ? sel : i;
        if (!valid(i)) return;
        var entry = rows[i];
        if (entry.hasChildren) {
            openSubmenu(i, true);
            return;
        }
        panel.pop = "";
        entry.activate();
    }

    Flickable {
        id: flick
        anchors { fill: parent; margins: 5 }
        clip: contentHeight > height
        interactive: contentHeight > height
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
                    readonly property bool keySel: root.sel === it.index
                    host: root.host
                    barPal: root.barPal
                    fontFamily: root.normalFont
                    width: menuCol.width
                    visible: modelData.visible
                    separator: modelData.separator
                    off: !modelData.enabled
                    selected: keySel
                    inactive: keySel && root.submenuActive && modelData.hasChildren
                    focusRing: keySel && root.kbNav
                    lead: root.hasLead
                    submenu: modelData.hasChildren
                    mark: modelData.toggleType === "none" || modelData.toggleState === 0 ? ""
                        : (modelData.toggleState < 0 ? "mixed" : (modelData.toggleType === "radio" ? "radio" : "check"))
                    label: modelData.label
                    shortcut: modelData.shortcut
                    mnemonicIndex: modelData.mnemonicIndex
                    showMnemonic: root.showMnemonics
                    Accessible.role: Accessible.MenuItem
                    Accessible.name: it.separator ? "" : it.modelData.label
                    Accessible.checkable: it.modelData.toggleType !== "none"
                    Accessible.checked: it.modelData.toggleState === 1
                    Accessible.focusable: !it.separator && !it.off
                    Accessible.focused: it.keySel
                    Accessible.onPressAction: root.activate(it.index)
                    onHoverEntered: root.hover(it.index)
                    onClicked: root.activate(it.index)
                }
            }
        }
    }
}
