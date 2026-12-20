import QtQuick
import UI
import Lerp.Core
import "HelpSearch.js" as HelpSearch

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
    // The bold app title can open the app's own application menu (Bar.appOwnMenu). The shell's
    // window rows (Hide, Show Hidden Windows, Force Quit) then follow it, minus the About and Quit
    // rows the app already has, so the app name has one menu, as on macOS.
    readonly property bool mergedAppMenu: level === 0 && panel.pop === "app" && panel.appTitleOwnMenu
    readonly property var shellTail: {
        if (!mergedAppMenu || !menuItem) return [];
        var own = menuItem.children, hasAbout = false, hasQuit = false;
        for (var i = 0; i < own.length; i++) {
            var l = String(own[i].label || "").toLowerCase();
            if (l.indexOf("about") === 0) hasAbout = true;
            if (/^(quit|exit)\b/.test(l)) hasQuit = true;
        }
        var src = host.menuModelFor("app"), out = [];
        var about = I18n.tr("About "), quit = I18n.tr("Quit ");
        for (var j = 0; j < src.length; j++) {
            var r = src[j];
            if (r.kind === "sep") {
                if (out.length > 0 && !out[out.length - 1].separator) out.push(tailRow(r));
                continue;
            }
            if (hasAbout && r.label.indexOf(about) === 0) continue;
            if (hasQuit && r.label.indexOf(quit) === 0) continue;
            if (out.length === 0) out.push(tailRow({ kind: "sep" }));
            out.push(tailRow(r));
        }
        while (out.length > 0 && out[out.length - 1].separator) out.pop();
        return out;
    }
    // A shell menu row shaped like an AppMenuItem.
    function tailRow(r) {
        var sep = r.kind === "sep";
        return {
            shellRow: true, visible: true, separator: sep, enabled: !sep && r.disabled !== true,
            label: sep ? "" : (r.displayLabel !== undefined ? r.displayLabel : r.label),
            shortcut: sep ? "" : (r.shortcut || ""), mnemonicIndex: -1, hasChildren: false,
            toggleType: "none", toggleState: 0, confirm: r.confirm === true,
            activate: function () { if (r.run) r.run(); }, aboutToShow: function () {}
        };
    }
    readonly property var rows: {
        var own = menuItem ? menuItem.children : [];
        if (shellTail.length === 0) return own;
        var out = [];
        for (var i = 0; i < own.length; i++) out.push(own[i]);
        return out.concat(shellTail);
    }
    readonly property bool hasLead: {
        for (var i = 0; i < rows.length; i++) if (rows[i].visible && rows[i].toggleType !== "none") return true;
        return false;
    }
    readonly property real popBottom: host.barH + host.popRoom - 10
    // Tahoe Help-menu search (bar.helpSearchStyle "tahoe"): a search field heads the Help menu and
    // lists matching items from the whole app menu; selecting one shows it (HelpShowcase).
    readonly property bool helpSearch: level === 0 && host.helpSearchStyle === "tahoe" && !!menuItem
        && HelpSearch.isHelpTitle(menuItem.label)
    property string query: ""
    property int resultSel: -1
    readonly property var liveResults: {
        void MenuService.appMenu.revision;
        return helpSearch ? HelpSearch.search(MenuService.appMenu.items, query) : [];
    }
    // Electron apps refill a submenu on aboutToShow: it is empty for a moment, then filled again.
    // The results keep the last match list through such a refill instead of collapsing the menu.
    property var results: []
    property string resultsQuery: ""
    onLiveResultsChanged: holdResults()
    onHelpSearchChanged: holdResults()
    function holdResults() {
        if (liveResults.length === 0 && results.length > 0 && helpSearch && query !== "" && query === resultsQuery) {
            if (!resultsGrace.running) resultsGrace.restart();
            return;
        }
        resultsGrace.stop();
        results = liveResults;
        resultsQuery = query;
    }
    Timer {
        id: resultsGrace
        interval: 150
        onTriggered: { root.results = root.liveResults; root.resultsQuery = root.query; }
    }
    Component.onCompleted: holdResults()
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
    width: helpSearch ? Math.max(360, Math.min(420, Math.ceil(naturalRowWidth) + 10))
        : Math.max(232, Math.min(420, Math.ceil(naturalRowWidth) + 10))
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
        resetSearch();
    }
    onVisibleChanged: {
        if (!visible && !liveItem) menuItem = null;
        if (visible && helpSearch) Qt.callLater(focusSearch);
    }
    onResultSelChanged: {
        panel.stopHelpShowcase();
        if (resultSel < 0) return;
        sel = -1;
        panel.closeAppSubmenus(0);
        showcaseTimer.restart();
    }
    onResultsChanged: if (resultSel >= results.length) resultSel = -1
    // Tahoe shows the item one run-loop turn (1 ms) after the selection settles.
    Timer {
        id: showcaseTimer
        interval: 1
        onTriggered: {
            var r = root.resultSel >= 0 ? root.results[root.resultSel] : null;
            if (r) root.panel.showHelpShowcase(r.path);
        }
    }

    function resetSearch() {
        resultSel = -1;
        if (searchInput.text !== "") searchInput.text = "";
        query = "";
        if (!helpSearch) return;
        sel = -1;
        // Ask lazily filled submenus for their entries so the search sees the whole tree.
        var lazy = HelpSearch.unloaded(MenuService.appMenu.items, 64);
        for (var i = 0; i < lazy.length; i++) lazy[i].aboutToShow();
        if (visible) Qt.callLater(focusSearch);
    }
    function focusSearch() {
        if (helpSearch && shown) searchInput.forceActiveFocus();
    }
    function activateResult(i) {
        var r = results[i];
        if (!r || !r.enabled) return;
        panel.pop = "";
        r.item.activate();
    }
    // Arrow keys from the search field walk the results, then the Help menu's own rows.
    function stepSearch(d) {
        var n = results.length;
        kbNav = true;
        if (resultSel >= 0) {
            if (d > 0 && resultSel + 1 < n) resultSel++;
            else if (d > 0) { resultSel = -1; sel = firstValid(); }
            else resultSel--;
        } else if (valid(sel)) {
            if (d < 0 && sel === firstValid()) {
                sel = -1;
                if (n > 0) resultSel = n - 1;
            } else move(d);
        } else if (n > 0) resultSel = d > 0 ? 0 : n - 1;
        else if (d > 0) sel = firstValid();
    }
    function searchKey(event) {
        var k = event.key;
        if (k === Qt.Key_Down || k === Qt.Key_Up) stepSearch(k === Qt.Key_Down ? 1 : -1);
        else if (k === Qt.Key_Return || k === Qt.Key_Enter) {
            if (resultSel >= 0) activateResult(resultSel);
            else if (valid(sel)) activate(sel);
        } else if (k === Qt.Key_Escape) {
            if (searchInput.text !== "") searchInput.text = "";
            else panel.pop = "";
        } else if ((k === Qt.Key_Left || k === Qt.Key_Right) && searchInput.text === "") {
            if (k === Qt.Key_Left) leftPressed();
            else rightPressed();
        } else {
            // Any other key stops the showcase at once (Tahoe stopShowcase:).
            panel.stopHelpShowcase();
            return;
        }
        event.accepted = true;
    }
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

    // Letters in an open app menu (GTK/Qt mnemonics, then macOS type-to-select):
    // 1. rows whose mnemonic is the letter: a single one activates (a submenu opens), several
    //    step the selection through them;
    // 2. Alt+letter with no such row goes to the bar title with that mnemonic (GTK/Qt menubar);
    // 3. otherwise the selection moves to the next row whose label starts with the typed letters;
    // 4. with no row at all, the letter is tried on the bar titles.
    onLetterPressed: (ch, alt) => {
        if (!alt && helpSearch) {
            searchInput.text += ch;
            focusSearch();
            return;
        }
        var hits = [];
        for (var i = 0; i < rows.length; i++) {
            var r = rows[i];
            if (!valid(i) || r.mnemonicIndex < 0) continue;
            if (r.label.charAt(r.mnemonicIndex).toLowerCase() === ch) hits.push(i);
        }
        kbNav = true;
        if (hits.length === 1) {
            sel = hits[0];
            activate(hits[0]);
            return;
        }
        if (hits.length > 1) {
            var next = hits[0];
            for (var h = 0; h < hits.length; h++) if (hits[h] > sel) { next = hits[h]; break; }
            sel = next;
            return;
        }
        if (alt && panel.mnemonicMenu(ch, true)) return;
        var t = typeSelect(ch, function (k) { return rows[k].label; });
        if (t >= 0) {
            sel = t;
            return;
        }
        panel.mnemonicMenu(ch, alt);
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
        resultSel = -1;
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
        if (entry.shellRow && entry.confirm && panel.armed !== entry.label) {
            panel.armed = entry.label;
            return;
        }
        panel.pop = "";
        entry.activate();
    }

    // While the search shows an item, the opened menus sit behind this one. They share the bar's
    // layer surface, so this menu's glass cannot blur them: a near-opaque backing stands in for it
    // (Lerp, bar.helpBackingStyle "lerp"). Tahoe keeps the plain glass, as macOS does not dim.
    Rectangle {
        anchors.fill: parent
        radius: 12
        visible: opacity > 0
        opacity: root.helpSearch && !!root.panel.helpShowcase && root.host.helpShowcaseDim ? 1 : 0
        color: root.host.panelDarkMode ? Qt.rgba(0.11, 0.11, 0.12, 0.92) : Qt.rgba(0.95, 0.95, 0.96, 0.92)
        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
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

            // Search area (SCTBackgroundView 360x40, field at 10,8 340x22 in the menu).
            Item {
                id: searchArea
                visible: root.helpSearch
                width: menuCol.width
                height: 40
                readonly property bool dark: root.host.panelDarkMode
                Rectangle {
                    id: fieldBox
                    x: 5; y: 8
                    width: parent.width - 10
                    height: 22
                    radius: height / 2
                    color: searchArea.dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.05)
                    border.width: 1
                    border.color: searchArea.dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.10)
                    // Keyboard focus ring (accent, outside the field).
                    Rectangle {
                        visible: searchInput.activeFocus
                        anchors.fill: parent
                        anchors.margins: -3
                        radius: height / 2
                        color: "transparent"
                        border.width: 3
                        border.color: Qt.rgba(root.host.accent.r, root.host.accent.g, root.host.accent.b, 0.5)
                    }
                    WGlyph {
                        id: searchGlyph
                        x: 7
                        anchors.verticalCenter: parent.verticalCenter
                        width: 13; height: 13
                        kind: "search"
                        color: searchArea.dark ? Qt.rgba(1, 1, 1, 0.55) : Qt.rgba(0, 0, 0, 0.50)
                    }
                    TextInput {
                        id: searchInput
                        anchors { left: searchGlyph.right; leftMargin: 5; right: parent.right; rightMargin: 9 }
                        anchors.verticalCenter: parent.verticalCenter
                        clip: true
                        color: searchArea.dark ? Qt.rgba(1, 1, 1, 0.90) : Qt.rgba(0, 0, 0, 0.85)
                        selectionColor: root.host.accent
                        selectedTextColor: "#FFFFFF"
                        font.family: root.normalFont
                        font.pixelSize: 13
                        renderType: Text.NativeRendering
                        Accessible.role: Accessible.EditableText
                        Accessible.name: I18n.tr("Search")
                        Accessible.searchEdit: true
                        onTextChanged: {
                            root.panel.stopHelpShowcase();
                            root.resultSel = -1;
                            if (text !== "") root.sel = -1;
                            root.query = text;
                        }
                        Keys.onPressed: event => root.searchKey(event)
                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            visible: searchInput.text === ""
                            text: I18n.tr("Search")
                            color: searchArea.dark ? Qt.rgba(1, 1, 1, 0.34) : Qt.rgba(0, 0, 0, 0.34)
                            font: searchInput.font
                            renderType: Text.NativeRendering
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.IBeamCursor
                        onPressed: mouse => { searchInput.forceActiveFocus(); mouse.accepted = false; }
                    }
                }
            }
            // Results (rows of 24 starting 5 below the search area), then a separator.
            Column {
                visible: root.helpSearch && root.results.length > 0
                width: menuCol.width
                topPadding: 5
                Repeater {
                    model: root.helpSearch ? root.results : []
                    delegate: HelpResultRow {
                        required property var modelData
                        required property int index
                        host: root.host
                        fontFamily: root.normalFont
                        width: menuCol.width
                        title: modelData.title
                        off: !modelData.enabled
                        selected: root.resultSel === index
                        onHoverEntered: { root.kbNav = false; root.resultSel = index; }
                        onClicked: root.activateResult(index)
                    }
                }
                MenuRow {
                    host: root.host
                    barPal: root.barPal
                    fontFamily: root.normalFont
                    width: menuCol.width
                    separator: true
                }
            }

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
                    readonly property bool armedNow: !!modelData.shellRow && modelData.confirm && root.panel.armed === modelData.label
                    danger: armedNow
                    label: armedNow ? I18n.tr("Click again to confirm") : modelData.label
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
