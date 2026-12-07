import QtQuick
import UI
import Quickshell
import Quickshell.Wayland
import LerpCore
import "."
import "dock"
import "DockRects.js" as DockRects
import "DockStackFan.js" as StackFan

PanelWindow {
    id: win
    required property var host
    required property var screenInfo
    readonly property var mon: screenInfo || ({})
    readonly property bool solid: GlassPolicy.panelSolid
    screen: screenInfo
    readonly property var sd: {
        Settings.generation;
        return (host && host.dockForScreen && screenInfo) ? host.dockForScreen(screenInfo.name) : ({});
    }
    readonly property DockViewMetrics metrics: DockViewMetrics {
        host: win.host
        screenCfg: win.sd
    }
    readonly property int dIconSize: {
        var base = metrics.iconSize;
        var sw = (screenInfo && screenInfo.width > 0) ? screenInfo.width : 0;
        var count = win.localAppCount + (host.hasDockPlugins ? host.dockPluginItems.length : 0);
        if (sw <= 0 || count <= 0) return base;
        var fixedW = host.hPad * 2
                     + Math.max(0, win.localAppCount + win.localSepCount - 1) * metrics.spacing
                     + win.localSepCount * host.sepWidth
                     + (host.hasDockPlugins ? metrics.spacing + Math.max(0, host.dockPluginItems.length - 1) * Math.max(2, Math.round(metrics.spacing / 2)) : 0);
        var avail = sw - 24 - fixedW;
        if (avail <= 0) return Math.min(base, 28);
        return Math.max(24, Math.min(base, Math.floor(avail / count)));
    }
    readonly property real dMagnification: metrics.magnification
    readonly property int dSpacing: metrics.spacing
    readonly property int dMargin: metrics.margin
    readonly property int dCornerRadius: metrics.cornerRadius
    readonly property string dHideMode: metrics.hideMode
    readonly property int dHideDelay: metrics.hideDelay
    readonly property bool dShowLabels: metrics.showLabels
    readonly property bool dShowIndicators: metrics.showIndicators
    readonly property bool dWindowCapture: metrics.windowCapture
    readonly property bool dBounceOnLaunch: metrics.bounceOnLaunch
    readonly property bool dIconTint: metrics.iconTint
    readonly property string dIconTintColor: metrics.iconTintColor
    readonly property real dIconTintStrength: metrics.iconTintStrength
    readonly property real dEffMag: metrics.effMag
    readonly property int dBgHeight: dIconSize + host.topPad + host.bottomPad
    readonly property real dMagRadius: (dIconSize + dSpacing) * 2.6
    readonly property int dWindowHeight: Math.min(metrics.windowHeight, screenInfo && screenInfo.height > 0 ? screenInfo.height : metrics.windowHeight)
    // Single animated gap value drives glass width (+pinGap), row center (-pinGap/2), and right-side cell shift (+pinGap).
    readonly property bool pinHere: host.pinDragActive && host.pinDragScreen === screenInfo.name
    property bool gapWanted: false
    readonly property real pinGapTarget: gapWanted ? win.dIconSize + win.dSpacing : 0
    property real pinGap: pinGapTarget
    Behavior on pinGap {
        enabled: !host.pinDropCommit
        NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic }
    }
    // Latched while the gap closes so cells right of it slide back with the glass instead of snapping.
    property int pinGapIndex: -1
    onPinGapChanged: if (pinGap <= 0 && !gapWanted) pinGapIndex = -1
    property real fileDragX: -1
    property int fileDropAt: -1
    onFileDragXChanged: recomputePinGap()
    function recomputePinGap() {
        var mode = pinHere ? "app" : (ui.fileDrag ? "path" : "");
        if (mode !== "app") host.setPinDropIndex(screenInfo.name, -1);
        if (mode !== "path") fileDropAt = -1;
        if (mode === "") {
            gapWanted = false;
            if (host.pinDropCommit) pinGapIndex = -1;
            return;
        }
        // Compare against rest positions (+pinGap/2 cancels the row's centering offset) so a still pointer does not oscillate.
        var x = mode === "app" ? host.pinDragX - screenInfo.x : win.fileDragX;
        var before = 0, gapAt = -1, lastIdx = -1, firstPath = -1, lastPathRight = -1, afterIdx = -1, afterMid = -1;
        for (var j = 0; j < rep.count; j++) {
            var c = rep.itemAt(j);
            var md = c ? c.cellData : null;
            if (!md || md.leaving) continue;
            var left = row.mapToItem(ui, c.x, 0).x + win.pinGap / 2;
            if (mode === "app") {
                if (!(md.kind === "app" && md.pinned === true && md.special !== "trash")) continue;
                if (left + c.width / 2 < x) before++;
                else if (gapAt < 0) gapAt = j;
                lastIdx = j;
                continue;
            }
            var isPath = md.kind === "folder" || md.kind === "file";
            if (isPath) {
                if (firstPath < 0) firstPath = j;
                if (left + c.width / 2 < x) before++;
                else if (gapAt < 0) gapAt = j;
                lastIdx = j; lastPathRight = left + c.width;
            } else if (afterIdx < 0 && md.tail === true) {
                afterIdx = j; afterMid = left + c.width / 2;
            }
        }
        if (mode === "app") {
            pinGapIndex = gapAt >= 0 ? gapAt : lastIdx + 1;
            gapWanted = true;
            host.setPinDropIndex(screenInfo.name, before);
            return;
        }
        // Only open a file-pin gap in the pinned paths zone; elsewhere drops target the hovered app.
        var slot = win.dIconSize + win.dSpacing;
        var startIdx = firstPath >= 0 ? firstPath : afterIdx;
        if (startIdx < 0) { gapWanted = false; fileDropAt = -1; return; }
        var startCell = rep.itemAt(startIdx);
        var zoneStart = row.mapToItem(ui, startCell.x, 0).x + win.pinGap / 2 - slot / 2;
        var zoneEnd = afterIdx >= 0 ? afterMid : lastPathRight + slot;
        if (x < zoneStart || x > zoneEnd) { gapWanted = false; fileDropAt = -1; return; }
        pinGapIndex = gapAt >= 0 ? gapAt : (afterIdx >= 0 ? afterIdx : lastIdx + 1);
        fileDropAt = before;
        gapWanted = true;
    }
    readonly property rect dockDropRect: Qt.rect(screenInfo.x, screenInfo.y + screenInfo.height - dWindowHeight,
                                                  screenInfo.width, dWindowHeight)
    visible: host.monitor === "" || screenInfo.name === host.monitor
    onVisibleChanged: { win.syncList(); rectTimer.restart(); }
    onScreenInfoChanged: { win.syncList(); host.setDockDropRect(screenInfo.name, dockDropRect); }
    onDockDropRectChanged: host.setDockDropRect(screenInfo.name, dockDropRect)

    // ScriptModel preserves delegate identity by key across rebuilds while visible data reads localMap.
    property var dockValues: []
    // Plain string keys: with object values and objectProp, ScriptModel rebinds existing delegates to
    // the next keys in place and drops the trailing ones, so a removed tile handed its (leaving,
    // collapsed) delegate to the Downloads stack, which then popped back in. Strings diff by value.
    ScriptModel { id: dockModel; values: win.dockValues }
    property var localItems: []
    property var localMap: ({})
    property var localKnown: ({})
    property var localLeaving: ({})
    property int localAppCount: 0
    property int localSepCount: 0
    property string localSig: ""
    readonly property real localTotalW0: Math.max(0, localAppCount * (win.dIconSize + win.dSpacing)
                                                     + localSepCount * (host.sepWidth + win.dSpacing) - win.dSpacing)
    readonly property real dDockPluginSpacing: Math.max(2, Math.round(win.dSpacing / 2))
    readonly property real dDockPluginsWidth: host.hasDockPlugins
        ? host.dockPluginItems.length * win.dIconSize + (host.dockPluginItems.length - 1) * win.dDockPluginSpacing : 0
    readonly property real dDockPluginsRoom: host.hasDockPlugins ? win.dDockPluginsWidth + win.dSpacing : 0

    function cloneCells(src) {
        var out = [];
        for (var i = 0; i < src.length; i++) {
            var cp = {};
            for (var f in src[i]) cp[f] = src[i][f];
            out.push(cp);
        }
        return out;
    }
    function syncList() {
        var now = Date.now();
        var scrName = win.mon && win.mon.name ? win.mon.name : "";
        var list = win.cloneCells(host.dockAppPrefix);
        list.push({ kind: "sep", key: "sep:win" });
        var wins = (win.visible && scrName !== "") ? (host.dockWins[scrName] || []) : [];
        for (var wj = 0; wj < wins.length; wj++) list.push(win.cloneCells([wins[wj]])[0]);
        if (wins.length > 0) list.push({ kind: "sep", key: "sep:trash" });
        var tail = win.cloneCells(host.dockAppTail);
        for (var tj = 0; tj < tail.length; tj++) list.push(tail[tj]);

        var firstBuild = (win.localSig === "");
        var liveKeys = {};
        for (var lq = 0; lq < list.length; lq++) if (list[lq].key) liveKeys[list[lq].key] = true;
        var LV = {};
        for (var lk2 in win.localLeaving) if (!liveKeys[lk2] && now - win.localLeaving[lk2] < host.leaveMs) LV[lk2] = win.localLeaving[lk2];
        if (!firstBuild) {
            var prev = win.localItems || [];
            for (var pv = 0; pv < prev.length; pv++) {
                var po = prev[pv];
                if (!po.key || liveKeys[po.key]) continue;
                if (LV[po.key] === undefined) { if (po.leaving) continue; LV[po.key] = now; }
                var at = 0;
                for (var pb = pv - 1; pb >= 0; pb--) {
                    var ix = -1;
                    for (var q = 0; q < list.length; q++) if (list[q].key === prev[pb].key) { ix = q; break; }
                    if (ix >= 0) { at = ix + 1; break; }
                }
                var cp = {};
                for (var f in po) cp[f] = po[f];
                cp.leaving = true; cp.leaveAt = LV[po.key]; cp.fresh = false;
                cp.tl = null; // Never capture a destroyed toplevel while its cell animates out.
                list.splice(at, 0, cp);
            }
        }
        win.localLeaving = LV;
        var anyLeaving = false;
        for (var lk3 in LV) { anyLeaving = true; break; }
        if (anyLeaving) leaveTimer.restart();

        var nowKeys = {}, nA = 0, nS = 0, sig = [];
        for (var n = 0; n < list.length; n++) {
            var it = list[n];
            it.nA = nA; it.nS = nS;
            if (it.kind === "sep") nS++; else nA++;
            if (it.key && !it.leaving) {
                it.fresh = !firstBuild && !win.localKnown[it.key];
                nowKeys[it.key] = true;
            }
            sig.push(it.kind + ":" + (it.key || "") + ":" + it.running + ":" + (it.pinned ? "P" : "") + ":" + (it.icon || "") + (it.leaving ? ":L" : ""));
        }
        win.localAppCount = nA;
        win.localSepCount = nS;
        win.localKnown = nowKeys;
        if (host.pinDropCommit || host.pinDropFull)
            for (var fq = 0; fq < list.length; fq++) list[fq].fresh = false;

        var s = sig.join("|");
        if (s !== win.localSig) {
            win.localSig = s;
            var map = {};
            for (var mi = 0; mi < list.length; mi++) map[list[mi].key] = list[mi];
            win.localMap = map;
            win.localItems = list;
            win.dockValues = list.map(function (it) { return String(it.key); });
        }
    }
    Timer { id: leaveTimer; interval: host.leaveMs + 30; onTriggered: win.syncList() }
    Connections {
        target: win.host
        function onRebuildTickChanged() { win.syncList(); }
        function onPinDragXChanged() { win.recomputePinGap(); }
        function onPinDragActiveChanged() { win.recomputePinGap(); }
    }
    Component.onCompleted: { win.syncList(); win.host.setDockDropRect(win.screenInfo.name, win.dockDropRect); }

    property var rectsSent: []
    function reportRects() {
        var entries = [], open = [], tiled = [], settling = false;
        if (win.visible && win.mon && win.mon.name) {
            for (var i = 0; i < rep.count; i++) {
                var c = rep.itemAt(i);
                if (!c || c.isSep || c.leavingCell || c.width <= 0) continue;
                if (c.appear < 0.999) settling = true;
                var md = c.cellData, tls = [];
                if (md.kind === "win") { if (md.tl) { tls = [md.tl]; tiled.push(md.tl); } }
                else if (md.kind === "app" && md.running && md.key) {
                    tls = host.windowsFor(md.key);
                    for (var k = 0; k < tls.length; k++) if (!host.isMinimizedTl(tls[k])) open.push(tls[k]);
                }
                if (tls.length === 0) continue;
                // Report revealed icon rect so minimize animations target the icon even while tucked.
                var r = DockRects.revealed(c.mapToItem(dock, 0, 0, c.width, c.height), dock.mapToItem(null, 0, 0),
                                           dock.y, ui.height - win.dMargin - dock.height);
                entries.push({ tls: tls, rect: r });
            }
            // macOS: an open window minimizes into the slot its tile will take at the right
            // of the Dock, not into its app icon. Restore still starts from the tile itself.
            var pending = open.filter(function (tl) { return tiled.indexOf(tl) < 0; });
            var slot = pending.length && host.minimizeTilesOn(win.mon.name)
                ? DockRects.minimizeSlot(win.localItems, win.dIconSize, win.dSpacing, host.sepWidth) : null;
            if (slot) {
                var cx = row.x + row.width / 2 - slot.rowWidth / 2 + slot.x;
                entries.push({ tls: pending, rect: DockRects.revealed({ x: cx, y: row.y, width: slot.width, height: win.dIconSize },
                    dock.mapToItem(null, 0, 0), dock.y, ui.height - win.dMargin - dock.height) });
            }
        }
        // A tile still growing in reports a short rect; look again once it has settled.
        if (settling) rectTimer.restart();
        var mine = win.mon.name || "";
        var p = DockRects.plan(entries, function (tl) {
            return DockRects.owns(mine, host.monitorNameOf(tl), host.monitor);
        }, win.rectsSent);
        for (var a = 0; a < p.set.length; a++) {
            try { p.set[a].tl.setRectangle(win, Qt.rect(p.set[a].rect.x, p.set[a].rect.y, p.set[a].rect.width, p.set[a].rect.height)); } catch (e) {}
        }
        for (var b = 0; b < p.clear.length; b++) { try { p.clear[b].unsetRectangle(); } catch (e2) {} }
        win.rectsSent = p.want;
    }
    Timer { id: rectTimer; interval: 250; onTriggered: win.reportRects() }
    Connections { target: ToplevelManager.toplevels; function onValuesChanged() { rectTimer.restart(); } }
    Connections { target: win.host; function onRebuildTickChanged() { rectTimer.restart(); } }
    Connections { target: ui; function onTuckedChanged() { rectTimer.restart(); } }
    Connections { target: hh; function onHoveredChanged() { rectTimer.restart(); } }
    Connections {
        target: rep
        function onItemAdded() { rectTimer.restart(); }
        function onItemRemoved() { rectTimer.restart(); }
    }
    onWidthChanged: rectTimer.restart()
    onDIconSizeChanged: rectTimer.restart()
    Component.onDestruction: {
        for (var i = 0; i < win.rectsSent.length; i++) { try { win.rectsSent[i].tl.unsetRectangle(); } catch (e) {} }
    }

    anchors { left: true; right: true; bottom: true }
    // Keep surface height constant so opening menus or folder stacks never reallocates the Wayland buffer; maskItem clips input.
    implicitHeight: win.dWindowHeight
    color: "transparent"

    exclusionMode: ExclusionMode.Normal
    exclusiveZone: win.dHideMode === "never" ? win.dBgHeight + win.dMargin : 0

    WlrLayershell.namespace: "lerp-dock"
    WlrLayershell.layer: WlrLayer.Top

    mask: Region { item: maskItem }

    IdleInhibitor { window: win; enabled: DesktopToolsService.keepAwake }

    // Click-through full-screen overlay so torn-off icons/windows can travel above the Dock strip.
    DockTearWindow {
        id: tearWin
        host: win.host
        mon: win.mon
        dockWinHeight: win.height
        iconSize: win.dIconSize
        activeTop: ui.activeTop
        onTearEnded: {
            ui.justDragged = true;
            Qt.callLater(function () { ui.justDragged = false; });
        }
    }

    Item {
        id: ui
        anchors.fill: parent

        // Throttle raw pointer x into mx once per frame without per-event QML signals.
        property real mx: 0
        readonly property var ptr: ({ x: 0, y: 0 })
        property bool ptrDirty: false
        property int tipSettle: 0
        property bool pointerInBand: false
        property Item pendingTipCell: null
        property Item tipCell: null
        property var tipCellData: ({ kind: "sep", name: "" })
        property real tipAnchorX: 0
        property real tipAnchorY: 0
        readonly property bool tipOn: win.dShowLabels && tipCell !== null && !ui.menuOpen && !ui.dragging && !ui.tucked
        onTipOnChanged: if (tipOn) tipSettle = 2
        function clearTip(c) {
            if (pendingTipCell === c) { pendingTipCell = null; tipDwell.stop(); }
            if (tipCell === c) tipCell = null;
        }
        function syncTipAnchor() {
            var c = ui.tipCell;
            if (!c || !c.iconImg) return;
            ui.tipAnchorX = row.x + c.x + c.width / 2;
            ui.tipAnchorY = row.y + c.height - c.iconImg.height - c.iconImg.lift;
        }
        Timer {
            id: tipDwell
            interval: 90
            onTriggered: {
                if (ui.pendingTipCell && !ui.pendingTipCell.isSep) {
                    ui.tipCell = ui.pendingTipCell;
                    ui.tipCellData = ui.pendingTipCell.cellData;
                    ui.tipSettle = 2;
                    ui.syncTipAnchor();
                }
            }
        }
        readonly property bool strengthMoving: ui.strength > 0.001 && ui.strength < 0.999
        FrameAnimation {
            running: (hh.hovered && !ui.dragging && ui.ptrDirty) || (ui.tipOn && (ui.tipSettle > 0 || ui.strengthMoving))
            onTriggered: {
                if (ui.ptrDirty) {
                    ui.ptrDirty = false;
                    if (hh.hovered && !ui.dragging && ui.mx !== ui.ptr.x && (!ui.menuOpen || ui.ptr.y > ui.activeTop))
                        ui.mx = ui.ptr.x;
                    if (ui.tipOn) ui.tipSettle = 2;
                }
                if (ui.tipOn) {
                    ui.syncTipAnchor();
                    if (!ui.strengthMoving && ui.tipSettle > 0)
                        ui.tipSettle--;
                }
            }
        }
        property bool revealed: false
        property var stackItem: null
        // The open stack's tile. stackCx is a binding over its geometry, so the fan follows the tile
        // whenever magnification (pointer x), pin gaps or a rebuild move it.
        property Item stackCell: null
        property real stackCxFallback: 0
        readonly property real stackCx: stackCell ? StackFan.tileCenterX(dock.x, row.x, stackCell) : stackCxFallback
        onStackItemChanged: {
            if (stackItem !== null) return;
            stackCell = null;
            if (!hh.hovered) hideTimer.restart();
        }
        property bool stackSlow: false
        // slow: Shift was held on the click (Tahoe's slow-motion open).
        function openStack(cell, it, slow) {
            if (host.stackViewOf(it.path) === "list") { openListMenu(cell, it); return; }
            stackCxFallback = cell ? cell.mapToItem(ui, cell.width / 2, 0).x : ui.width / 2;
            stackSlow = slow === true;
            stackCell = cell;
            stackItem = it;
            host.loadStack(it.path);
        }
        // List view: the folder as this tile's Dock menu, rebuilt when its listing arrives.
        property string listPath: ""
        function openListMenu(cell, it) {
            stackItem = null;
            listPath = host.expandPath(it.path);
            host.loadStack(it.path);
            ui.menuCx = cell ? cell.mapToItem(ui, cell.width / 2, 0).x : ui.width / 2;
            ui.menuModel = host.stackListMenu(listPath);
            ui.menuCell = cell;
            ui.menuItem = it;
            ui.syncMenu();
        }
        property var menuItem: null
        property var menuModel: []
        onMenuItemChanged: {
            if (menuItem === null || menuItem.kind !== "folder" || host.expandPath(menuItem.path) !== listPath) listPath = "";
            if (menuItem === null) {
                menuCell = null;
                menuIconTop = -1;
                menuSyncActive = false;
            }
        }
        property Item menuCell: null
        property real menuIconTop: -1
        property bool menuSyncActive: false
        property int menuSettle: 0
        onMenuCellChanged: {
            if (menuCell !== null) {
                menuSettle = 3;
                menuSyncActive = true;
            } else {
                menuSyncActive = false;
            }
        }
        function wakeMenuSync() {
            if (ui.menuOpen && ui.menuCell !== null) {
                ui.menuSettle = 3;
                ui.menuSyncActive = true;
            }
        }
        function syncMenu() {
            var c = menuCell;
            if (!c || !c.iconImg) { menuSyncActive = false; return; }
            var moved = false;
            var p = c.mapToItem(ui, c.width / 2, 0);
            if (Math.abs(p.x - menuCx) > 0.05) { menuCx = p.x; moved = true; }
            var t = c.iconImg.mapToItem(ui, 0, 0).y;
            if (Math.abs(t - menuIconTop) > 0.05) { menuIconTop = t; moved = true; }
            if (menu.menuTailX < 0) { menu.updateMenuTail(); moved = true; }
            if (moved || ui.strengthMoving) {
                menuSettle = 2;
            } else if (--menuSettle <= 0) {
                menuSyncActive = false;
            }
        }
        FrameAnimation { running: ui.menuOpen && ui.menuCell !== null && ui.menuSyncActive; onTriggered: ui.syncMenu() }
        property real menuCx: 0
        readonly property bool menuOpen: menuItem !== null
        readonly property bool wantsHide: win.dHideMode === "always"
            || (win.dHideMode === "smart" && host.busyMonitors[win.mon.name] === true)
        property bool dragging: false
        property int dragIndex: -1
        property int dragTarget: -1
        property string dragKey: ""
        property bool dragTail: false
        property real dragPressX: 0
        property real dragDelta: 0
        property real dragShiftW: 0
        property bool justDragged: false
        readonly property bool tearing: tearWin.tearing
        function startTear(item, src, homeX, homeY, startX, startY) {
            if (dragging) { dragTarget = dragIndex; endDrag(); }
            menuItem = null;
            tearWin.beginTear(item, src, homeX, homeY, startX, startY);
        }

        function pinnedCount() {
            var n = 0;
            for (var i = 0; i < win.localItems.length; i++) {
                var it = win.localItems[i];
                if (it.kind === "app" && it.pinned && (!it.special || it.special === "apps")) n++;
                else break;
            }
            return n;
        }
        function naturalCenter(i) {
            var c = rep.itemAt(i);
            return c ? row.mapToItem(ui, c.x + c.width / 2, 0).x : 0;
        }
        function beginDrag(index, key, pressX, shiftW) {
            menuItem = null;
            dragIndex = index;
            dragTarget = index;
            dragKey = key;
            dragTail = index >= pinnedCount();
            dragPressX = pressX;
            dragDelta = 0;
            dragShiftW = shiftW;
            dragging = true;
        }
        function dragUpdate(absX) {
            dragDelta = absX - dragPressX;
            var center = naturalCenter(dragIndex) + dragDelta;
            var P = pinnedCount(), t = 0;
            for (var j = 0; j < P; j++) {
                if (j === dragIndex) continue;
                if (naturalCenter(j) < center) t++;
            }
            // from its default spot "Apps" only moves once it is dropped among the pinned icons
            if (dragTail) { dragTarget = (t >= P) ? dragIndex : t; return; }
            dragTarget = t;
        }
        function shiftFor(i) {
            if (dragIndex < i && i <= dragTarget) return -dragShiftW;
            if (dragTarget <= i && i < dragIndex) return dragShiftW;
            return 0;
        }
        function endDrag() {
            var from = dragIndex, to = dragTarget;
            dragging = false;
            dragKey = "";
            dragIndex = -1;
            dragTarget = -1;
            dragTail = false;
            dragDelta = 0;
            justDragged = true;
            Qt.callLater(function () { ui.justDragged = false; });
            if (to !== from) host.reorderPinned(win.localItems, from, to);
        }

        property bool fileDrag: false
        property bool dragHover: false
        onFileDragChanged: win.recomputePinGap()
        Timer { id: fileDragEnd; interval: 60; onTriggered: { dropHover.clear(); ui.fileDrag = false; ui.dragHover = false; hideTimer.restart(); } }
        // Which Trash/folder tile is darkened under a file drag (one for the whole Dock).
        DockDropHover { id: dropHover }
        function fileDragEnter(drag, xInUi) {
            drag.accept(Qt.CopyAction); // CopyAction only; Move would delete source files in the file manager.
            dropHover.clear();
            fileDragEnd.stop();
            if (!ui.fileDrag) host.probeDragUrls(drag.urls);
            ui.revealed = true;
            hideTimer.stop();
            win.fileDragX = xInUi;
            ui.dragHover = true;
            ui.fileDrag = true;
        }
        function trashDragEnter(drag, cellKey) {
            if (!drag.hasUrls) { anyDragEnter(drag); return; }
            drag.accept(Qt.CopyAction);
            dropHover.over(cellKey);
            fileDragEnd.stop();
            ui.revealed = true;
            hideTimer.stop();
            ui.dragHover = true;
            ui.fileDrag = false;
        }
        function trashDrop(drop) {
            fileDragEnd.restart();
            host.trashDroppedUrls(drop.urls);
        }
        function folderDrop(path, drop) {
            fileDragEnd.restart();
            if (host.dropIntoFolder(path, drop.urls) && host.bar) host.bar.playSound("pop", 0.5);
        }
        function anyDragEnter(drag) {
            drag.accepted = false;
            dropHover.clear();
            fileDragEnd.restart();
            ui.revealed = true;
            hideTimer.stop();
        }
        function fileDropPin(drop) {
            var at = win.fileDropAt, inZone = win.gapWanted;
            host.beginDropCommit();
            ui.fileDrag = false;
            var ok = host.pinDroppedUrls(drop.urls, inZone ? at : undefined);
            host.endDropCommit();
            ui.dragHover = false;
            hideTimer.restart();
            return ok;
        }
        readonly property bool tucked: wantsHide && !revealed && !menuOpen && !dragging && !tearing && !fileDrag && !dragHover
        readonly property real refLeft: (width - win.localTotalW0 - win.dDockPluginsRoom) / 2
        readonly property real activeTop: height - win.dMargin - win.dBgHeight
                                          - win.dIconSize * (win.dEffMag - 1) - 12
        readonly property bool active: dragging || (hh.hovered && !tucked && pointerInBand)
        property real strength: active ? 1 : 0
        Behavior on strength { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
        onStrengthChanged: {
            if (ui.tipOn) ui.tipSettle = 2;
            ui.wakeMenuSync();
        }

        HoverHandler {
            id: hh
            onPointChanged: {
                if (!hovered || ui.dragging) return;
                var pt = point.position;
                ui.ptr.x = pt.x;
                ui.ptr.y = pt.y;
                ui.ptrDirty = true;
                var inBand = pt.y > ui.activeTop || (ui.menuOpen && pt.y > menu.y);
                if (inBand !== ui.pointerInBand) ui.pointerInBand = inBand;
                if (ui.strength < 0.02) ui.mx = pt.x;
                ui.wakeMenuSync();
            }
            onHoveredChanged: {
                if (hovered) { hideTimer.stop(); ui.revealed = true; ui.ptrDirty = true; }
                else { ui.ptrDirty = false; ui.pointerInBand = false; ui.clearTip(ui.pendingTipCell); ui.tipCell = null; hideTimer.restart(); }
            }
        }
        Timer { id: hideTimer; interval: win.dHideDelay; onTriggered: if (!ui.dragging && ui.stackItem === null) ui.revealed = false }

        Item {
            id: maskItem
            readonly property bool fullInput: ui.menuOpen
            readonly property real dockRestY: ui.height - win.dMargin - win.dBgHeight
            readonly property real restDockW: win.localTotalW0 + host.hPad * 2 + win.dDockPluginsRoom + win.pinGap
            // Keep one fixed hover mask width so the input region and SDF buffer stay stable mid-sweep.
            readonly property real hoverMaskW: Math.min(ui.width, Math.ceil((restDockW + (win.dEffMag - 1) * win.dIconSize * 3.2 + 16) / 64) * 64)
            readonly property real maskW: (hh.hovered || ui.strength > 0.01) ? hoverMaskW : restDockW
            readonly property bool dockVisible: dock.y < ui.height - 3
            x: fullInput ? 0 : (ui.width - maskW) / 2
            width: fullInput ? ui.width : maskW
            y: fullInput ? 0 : (ui.tucked ? (dockVisible ? dockRestY : ui.height - 3) : ((hh.hovered || ui.fileDrag || ui.dragHover || ui.strength > 0.01) ? ui.activeTop : dockRestY))
            height: ui.height - y
        }

        DropArea {
            id: fileDrop
            x: maskItem.x; y: maskItem.y; width: maskItem.width; height: maskItem.height
            onEntered: drag => {
                if (!drag.hasUrls) { ui.anyDragEnter(drag); return; }
                ui.fileDragEnter(drag, fileDrop.x + drag.x);
            }
            onPositionChanged: drag => {
                fileDragEnd.stop();
                if (drag.hasUrls) win.fileDragX = fileDrop.x + drag.x;
            }
            onExited: fileDragEnd.restart()
            onDropped: drop => {
                if (!drop.hasUrls) { drop.accepted = false; fileDragEnd.restart(); return; }
                drop.accept(Qt.CopyAction);
                win.fileDragX = fileDrop.x + drop.x;
                if (ui.fileDropPin(drop) && host.bar) host.bar.playSound("pop", 0.5);
            }
        }

        Item {
            id: dock
            readonly property real targetY: ui.height - win.dMargin - height + (ui.tucked ? height + win.dMargin + 6 : 0)
            width: row.width + host.hPad * 2 + win.dDockPluginsRoom + win.pinGap
            height: win.dBgHeight
            anchors.horizontalCenter: parent.horizontalCenter
            y: targetY
            Behavior on y { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }

            DockGlassChrome {
                anchors.fill: parent
                host: win.host
                solid: win.solid
                cornerRadius: win.dCornerRadius
                bgHeight: win.dBgHeight
                paneColor: GlassPolicy.paneColor(host.dockDark, host.glassOpacity)
            }

            Row {
                id: row
                spacing: win.dSpacing
                height: win.dIconSize
                anchors.horizontalCenter: parent.horizontalCenter
                // leave room for the plugin strip on the right so the two
                // rows never overlap inside the glass
                anchors.horizontalCenterOffset: -win.dDockPluginsRoom / 2 - win.pinGap / 2
                anchors.bottom: parent.bottom
                anchors.bottomMargin: host.bottomPad

                Repeater {
                    id: rep
                    model: dockModel

                    delegate: Item {
                        id: cell
                        required property var modelData          // ScriptModel value: the cell key
                        required property int index
                        readonly property string key: modelData !== undefined && modelData !== null ? String(modelData) : ""
                        readonly property var cellData: win.localMap[key] || ({ kind: "sep", key: key, nA: 0, nS: 0 })
                        readonly property bool isSep: cellData.kind === "sep"
                        // spring-loading: a file held over an app opens it, so the file can be
                        // dropped anywhere inside that app (not while it is over the pinned-paths gap)
                        Timer {
                            id: dropSpring
                            interval: 550
                            repeat: false
                            onTriggered: if (!win.gapWanted) host.springApp(cell.cellData, win.mon.name)
                        }
                        readonly property bool canDrag: !isSep && cellData.kind === "app" && ((cellData.pinned === true && !cellData.special) || cellData.special === "apps")
                        readonly property bool torn: ui.tearing && tearWin.tearItem && !isSep && tearWin.tearItem.key === cellData.key
                        opacity: (torn ? 0.3 : (isDragged ? 0.92 : 1)) * (leavingCell ? appear : 1)
                        Behavior on opacity {
                            NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic }
                        }
                        readonly property bool isDragged: ui.dragging && cellData.key === ui.dragKey

                        // 0 left of the drag-to-pin gap, 1 right of it. Only eases when the gap
                        // moves under the pointer; when the gap first appears (pinGap still 0) it
                        // snaps, so the shift is exactly win.pinGap and stays in step with the glass.
                        property real pinSide: (win.pinGapIndex >= 0 && index >= win.pinGapIndex) ? 1 : 0
                        Behavior on pinSide {
                            enabled: win.pinGap > 0.5 && !host.pinDropCommit
                            NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic }
                        }
                        readonly property real pinShift: pinSide * win.pinGap
                        property real dx: {
                            if (!ui.dragging) return 0;
                            if (isSep && !ui.dragTail) return 0;
                            if (isDragged) return ui.dragDelta;
                            return ui.shiftFor(index);
                        }
                        Behavior on dx {
                            enabled: !cell.isDragged
                            NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic }
                        }
                        transform: Translate { x: cell.dx + cell.pinShift }
                        z: isDragged ? 100 : 0

                        readonly property Item iconImg: tileVisual.iconImg
                        readonly property bool leavingCell: cellData.leaving === true
                        property real appear: cellData.fresh ? 0 : 1
                        Behavior on appear { NumberAnimation { duration: cell.leavingCell ? host.leaveMs : 320; easing.type: cell.leavingCell ? Easing.InOutCubic : Easing.OutCubic } }
                        // a child timer, not Qt.callLater: the closure outlived the cell when the
                        // dock rebuilt, which spammed "bounceStep is not a function"
                        Timer {
                            interval: 0; running: true; repeat: false
                            onTriggered: { cell.appear = cell.leavingCell ? 0 : 1; tileVisual.bounceStep(); }
                        }
                        onLeavingCellChanged: appear = leavingCell ? 0 : 1
                        enabled: !leavingCell

                        readonly property real c0: cellData.nA * (win.dIconSize + win.dSpacing)
                                                   + cellData.nS * (host.sepWidth + win.dSpacing)
                                                   + (isSep ? host.sepWidth : win.dIconSize) / 2
                        readonly property real s: {
                            if (isSep || ui.strength <= 0.001) return 1;
                            var dist = Math.abs(ui.mx - ui.refLeft - cell.c0);
                            var R = win.dMagRadius;
                            var f = dist < R ? 0.5 * (1 + Math.cos(Math.PI * dist / R)) : 0;
                            return 1 + (win.dEffMag - 1) * f * ui.strength;
                        }

                        width: isSep ? host.sepWidth * appear : win.dIconSize * s * appear
                        height: win.dIconSize

                        DockTileVisual {
                            id: tileVisual
                            host: win.host
                            mon: win.mon
                            cellData: cell.cellData
                            isSep: cell.isSep
                            // A file held over the Trash or a folder darkens it like a press, as macOS does.
                            pressed: ma.pressed || cellDrop.lit
                            windowVisible: win.visible
                            tucked: ui.tucked
                            iconSize: win.dIconSize
                            effMag: win.dEffMag
                            magnification: win.dMagnification
                            scaleFactor: cell.s
                            appear: cell.appear
                            strength: ui.strength
                            showIndicators: win.dShowIndicators
                            windowCapture: win.dWindowCapture
                            bounceOnLaunch: win.dBounceOnLaunch
                            iconTint: win.dIconTint
                            iconTintColor: win.dIconTintColor
                            iconTintStrength: win.dIconTintStrength
                            surfaceX: ui.strength <= 0.01 ? (dock.x + row.x + cell.x) : 0
                            surfaceY: ui.strength <= 0.01 ? (dock.y + row.y) : 0
                        }

                        Connections {
                            target: ma
                            function onContainsMouseChanged() {
                                if (ma.containsMouse && !cell.isSep && !ma.pressed) {
                                    ui.pendingTipCell = cell;
                                    tipDwell.restart();
                                } else {
                                    ui.clearTip(cell);
                                }
                            }
                            function onPressedChanged() { if (ma.pressed) ui.clearTip(cell); }
                        }
                        Component.onDestruction: ui.clearTip(cell)

                        MouseArea {
                            id: ma
                            visible: !cell.isSep
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: -host.bottomPad
                            width: cell.width
                            height: tileVisual.iconHeight + host.bottomPad
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                            property real pressX: 0

                            property real pressY: 0
                            onPressed: mouse => {
                                if (mouse.button === Qt.LeftButton) {
                                    var pp = ma.mapToItem(ui, mouse.x, mouse.y);
                                    pressX = pp.x; pressY = pp.y;
                                }
                            }
                            onPositionChanged: mouse => {
                                if (!(pressedButtons & Qt.LeftButton) || cell.isSep) return;
                                var ap = ma.mapToItem(ui, mouse.x, mouse.y);
                                // pulled up out of the Dock → tear the icon off (any app icon, pinned or running)
                                if (ui.tearing) { tearWin.updatePosition(ap.x, ap.y); return; }
                                if (pressY - ap.y > 56 && (cell.cellData.kind === "app" || cell.cellData.kind === "win") && !cell.cellData.special) {
                                    var home = tileVisual.iconImg.mapToItem(ui, tileVisual.iconImg.width / 2, tileVisual.iconImg.height / 2);
                                    ui.startTear(cell.cellData, host.cellIconSrc(cell.cellData), home.x, home.y, ap.x, ap.y);
                                    return;
                                }
                                if (!cell.canDrag) return;
                                var ax = ap.x;
                                if (!ui.dragging) {
                                    if (Math.abs(ax - pressX) < 8) return;
                                    ui.beginDrag(cell.index, cell.cellData.key, pressX, cell.width + win.dSpacing);
                                }
                                if (cell.isDragged) ui.dragUpdate(ax);
                            }
                            onReleased: mouse => {
                                if (ui.tearing) { tearWin.endTear(); return; }
                                if (ui.dragging && cell.isDragged) ui.endDrag();
                            }
                            // wheel over an app icon cycles that app's windows; folders, Trash and apps pass the wheel on
                            onWheel: wheel => { wheel.accepted = host.wheelCycle(cell.cellData, wheel, win.mon.name); }
                            onClicked: mouse => {
                                if (ui.justDragged) return;
                                // A click on any other Dock item closes an open stack, as on macOS.
                                if (ui.stackItem && ui.stackItem.key !== cell.cellData.key) ui.stackItem = null;
                                if (mouse.button === Qt.RightButton) {
                                    ui.menuCx = cell.mapToItem(ui, cell.width / 2, 0).x;
                                    ui.menuModel = host.menuFor(cell.cellData, win.mon.name);
                                    ui.menuCell = cell;
                                    ui.menuItem = cell.cellData;
                                    ui.syncMenu();
                                } else if (cell.cellData.kind === "file") {
                                    host.openPinnedFile(cell.cellData.path);
                                } else if (cell.cellData.kind === "folder") {
                                    if (ui.stackItem && ui.stackItem.key === cell.cellData.key) { ui.stackItem = null; return; }
                                    ui.openStack(cell, cell.cellData, (mouse.modifiers & Qt.ShiftModifier) !== 0);
                                    if (host.bar) host.bar.playSound("pop", 0.5);
                                } else {
                                    host.activate(cell.cellData, mouse.button === Qt.MiddleButton, win.mon.name);
                                }
                            }
                        }

                        DropArea {
                            id: cellDrop
                            readonly property bool lit: dropHover.isLit(cell.key, containsDrag)
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: -host.bottomPad
                            width: cell.width
                            height: tileVisual.iconHeight + host.bottomPad
                            // Trash and folder stacks are drop targets themselves (no pin gap opens over them).
                            readonly property bool targetCell: cell.cellData.special === "trash" || cell.cellData.kind === "folder"
                            enabled: !cell.isSep && ((cell.cellData.kind === "app" && (!cell.cellData.special || cell.cellData.special === "trash")) || cell.cellData.kind === "win" || cell.cellData.kind === "folder")
                            onEntered: drag => {
                                if (targetCell) { ui.trashDragEnter(drag, cell.key); return; }
                                if (drag.hasUrls) { ui.fileDragEnter(drag, cell.mapToItem(ui, drag.x, 0).x); dropSpring.restart(); }
                                else ui.anyDragEnter(drag);
                            }
                            onPositionChanged: drag => {
                                fileDragEnd.stop();
                                if (targetCell) { dropHover.over(cell.key); return; }
                                if (drag.hasUrls) win.fileDragX = cell.mapToItem(ui, drag.x, 0).x;
                            }
                            onExited: { dropHover.left(cell.key); dropSpring.stop(); fileDragEnd.restart(); }
                            onDropped: drop => {
                                dropHover.left(cell.key);
                                dropSpring.stop();
                                if (!drop.hasUrls) { drop.accepted = false; fileDragEnd.restart(); return; }
                                drop.accept(Qt.CopyAction);   // never Move: the file manager would delete the source
                                if (cell.cellData.special === "trash") { ui.trashDrop(drop); return; }
                                if (cell.cellData.kind === "folder") { ui.folderDrop(cell.cellData.path, drop); return; }
                                win.fileDragX = cell.mapToItem(ui, drop.x, 0).x;
                                // over an app, outside the folders part: open the files with it
                                if (!win.gapWanted) { fileDragEnd.restart(); host.openDroppedFiles(cell.cellData, drop.urls); }
                                else ui.fileDropPin(drop);
                            }
                        }
                    }
                }
            }

            DockHoverLabel {
                id: sharedTip
                z: 20
                visible: opacity > 0.001
                opacity: ui.tipOn ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.fast } }
                host: win.host
                cellData: ui.tipCell ? ui.tipCell.cellData : ui.tipCellData
                isSep: !cellData || cellData.kind === "sep"
                // Keep shadow below the 0.21 dock layer ignore_alpha threshold.
                shadowDark: 0.20
                shadowLight: 0.18
                x: Math.round(ui.tipAnchorX - width / 2)
                y: Math.round(ui.tipAnchorY - height - Math.round(9 * host.labelK))
            }

            Row {
                id: dockPlugins
                visible: host.hasDockPlugins
                spacing: win.dDockPluginSpacing
                height: win.dIconSize
                anchors.right: parent.right
                anchors.rightMargin: host.hPad
                anchors.bottom: parent.bottom
                anchors.bottomMargin: host.bottomPad

                Repeater {
                    model: host.dockPluginItems
                    delegate: PluginLoader {
                        required property var modelData
                        descriptor: modelData
                        entryUrl: modelData.dockEntryUrl
                        fillItem: true
                        width: win.dIconSize
                        height: win.dIconSize
                    }
                }
            }
        }

        Connections {
            target: win.host
            function onStackFilesChanged() { if (ui.listPath !== "" && ui.menuOpen) ui.menuModel = host.stackListMenu(ui.listPath); }
            function onStackRequest(path) {
                var it = null;
                for (var i = 0; i < host.dockAppTail.length; i++) {
                    var m = host.dockAppTail[i];
                    if (m.kind === "folder" && m.path === path) { it = m; break; }
                }
                if (!it) return;
                // Like a click on the tile: a second request closes the open stack or List menu.
                if (ui.stackItem && ui.stackItem.key === it.key) { ui.stackItem = null; return; }
                if (ui.listPath !== "" && ui.menuItem && ui.menuItem.key === it.key) { ui.menuItem = null; return; }
                var c = null;
                for (var j = 0; j < rep.count && !c; j++) {
                    var r = rep.itemAt(j);
                    if (r && r.cellData && r.cellData.key === it.key) c = r;
                }
                ui.openStack(c, it);
            }
        }

        // The stack gets a full-screen surface of its own, so a tall fan is never clipped by the Dock's.
        // Its input covers the screen (a click outside closes the stack) except the Dock background,
        // which keeps working while the stack is open.
        PanelWindow {
            id: stackWin
            screen: win.screenInfo
            anchors { left: true; right: true; top: true; bottom: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            visible: folderStack.active
            WlrLayershell.namespace: "lerp-dock"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: folderStack.shown && !folderStack.dragging ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            mask: Region {
                item: folderStack.shown && !folderStack.dragging ? folderStack : null
                Region { item: stackDockHole; intersection: Intersection.Subtract }
            }

            readonly property real dockOffset: height - win.dWindowHeight
            // The stack hangs from the Dock's resting top, so a tucked or magnified Dock does not move it.
            readonly property real dockTop: dockOffset + ui.height - win.dMargin - win.dBgHeight

            Item {
                id: stackDockHole
                x: dock.x
                y: stackWin.dockTop
                width: dock.width
                height: stackWin.height - y
            }

            DockFolderStack {
                id: folderStack
                anchors.fill: parent
                host: win.host
                files: host.stackFiles
                folder: host.stackPath
                total: host.stackTotal
                ready: host.stackReady
                viewAs: host.stackViewOf(host.stackPath)
                slow: ui.stackSlow
                anchorX: ui.stackCx
                tileTop: stackWin.dockTop + host.topPad
                dockTop: stackWin.dockTop
                workTop: host.bar && host.bar.barEnabled ? host.bar.barH : 0
                shown: ui.stackItem !== null
                onClose: ui.stackItem = null
            }
        }

        PanelWindow {
            id: menuWin
            screen: win.screenInfo
            anchors { left: true; right: true; top: true; bottom: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            visible: ui.menuOpen || menu.opacity > 0
            WlrLayershell.namespace: "lerp-dock"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region { item: ui.menuOpen ? menuScrim : null }

            MouseArea {
                id: menuScrim
                anchors.fill: parent
                enabled: ui.menuOpen
                acceptedButtons: Qt.AllButtons
                onPressed: ui.menuItem = null
            }

            Item {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: win.dWindowHeight

                DockContextMenu {
                    id: menu
                    host: win.host
                    open: ui.menuOpen
                    menuModel: ui.menuModel
                    menuCx: ui.menuCx
                    menuIconTop: ui.menuIconTop
                    panelWidth: ui.width
                    fallbackY: ui.height - win.dMargin - win.dBgHeight - win.dIconSize * (win.dEffMag - 1)
                    shadowDark: 0.20
                    shadowLight: 0.18
                    onDismissed: ui.menuItem = null
                }
            }
        }
    }
}
