import QtQuick
import UI
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import Lerp.Core
import Lerp.System

PanelWindow {
    id: win
    required property var host
    required property var screenInfo
    readonly property var panelRef: ui
    required property var panelPal
    required property var pal
    required property var ccPal
    screen: screenInfo
    readonly property int barH: host.barHFor(screenInfo)
    readonly property real barPopupScale: host.barPopupScaleFor(screenInfo)
    readonly property real uiScale: host.uiScaleFor(screenInfo)

    anchors { left: true; right: true; top: true }
    implicitWidth: screenInfo ? screenInfo.width : 0
    implicitHeight: Math.min(win.barH + host.popRoom, screenInfo && screenInfo.height > 0 ? screenInfo.height : win.barH + host.popRoom)
    color: "transparent"
    visible: (ui.pop !== "" && ui.pop !== "spot") || (ui.toastsShown && host.notificationsEnabled) || ui.anyVisible

    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0

    WlrLayershell.namespace: "lerp-bar"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.margins.top: -win.barH
    // Keyboard-opened menus (⌃F2) need focus without a click.
    WlrLayershell.keyboardFocus: ui.pop !== "" ? (ui.menuKbMode ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand) : WlrKeyboardFocus.None

    mask: Region {
        Region { item: menuPop.visible ? menuPop : null }
        Region { item: appMenu0.visible ? appMenu0 : null }
        Region { item: appMenu1.visible ? appMenu1 : null }
        Region { item: appMenu2.visible ? appMenu2 : null }
        Region { item: appMenu3.visible ? appMenu3 : null }
        Region { item: appMenu4.visible ? appMenu4 : null }
        Region { item: appMenu5.visible ? appMenu5 : null }
        Region { item: appMenu6.visible ? appMenu6 : null }
        Region { item: appMenu7.visible ? appMenu7 : null }
        Region { item: helpShow.m0Item && helpShow.m0Item.visible ? helpShow.m0Item : null }
        Region { item: helpShow.m1Item && helpShow.m1Item.visible ? helpShow.m1Item : null }
        Region { item: helpShow.m2Item && helpShow.m2Item.visible ? helpShow.m2Item : null }
        Region { item: helpShow.m3Item && helpShow.m3Item.visible ? helpShow.m3Item : null }
        Region { item: helpShow.m4Item && helpShow.m4Item.visible ? helpShow.m4Item : null }
        Region { item: helpShow.m5Item && helpShow.m5Item.visible ? helpShow.m5Item : null }
        Region { item: helpShow.m6Item && helpShow.m6Item.visible ? helpShow.m6Item : null }
        Region { item: ccMask.active ? ccMask : null }
        Region { item: calMask.active ? calMask : null }
        Region { item: wifiPop.visible ? wifiPop : null }
        Region { item: btPop.visible ? btPop : null }
        Region { item: trayPop.visible ? trayPop : null }
        Region { item: notifMask.active ? notifMask : null }
        Region { item: toastMask }
        Region { item: volPop.visible ? volPop : null }
        Region { item: imePop.visible ? imePop : null }
        Region { item: ui.kbPop && ui.kbPop.visible ? ui.kbPop : null }
    }

    // Loads a visual popover on demand and keeps it mounted long enough for its close transition.
    component PopoverLoader: Loader {
        id: popLoader
        property bool wantOpen: false
        property int unloadMs: 420
        property bool keepAlive: false
        z: 10
        active: wantOpen || keepAlive
        onWantOpenChanged: {
            if (wantOpen) {
                unloadTimer.stop();
                keepAlive = true;
            } else if (keepAlive) {
                unloadTimer.restart();
            }
        }
        Timer {
            id: unloadTimer
            interval: popLoader.unloadMs
            onTriggered: popLoader.keepAlive = false
        }
    }

    Item {
        id: ui
        anchors.fill: parent

        readonly property int barH: win.barH
        readonly property real barPopupScale: win.barPopupScale
        readonly property real uiScale: win.uiScale
        readonly property var cc: ccLoader.item
        readonly property var cal: calLoader.item
        readonly property var notifPop: notifPopLoader.item
        readonly property var kbPop: kbPopLoader.item

        ScreenBar {
            id: screenBar
            host: win.host
            screenName: win.screenInfo.name
        }
        readonly property alias screenBar: screenBar
        property var stripRef: null

        property string pop: ""
        property bool barStripHovered: false
        readonly property real notifBackdropT: notifPop ? (notifPop.merging ? notifPop.chromeM : notifPop.t) : 0
        readonly property real notifFullH: notifPop ? notifPop.fullH : 0
        property real menuX: 0
        // Latched per popover family so opening another popover cannot shift one still fading out.
        property real menuDropX: 0
        property real trayX: 0
        property var menuModel: []
        property string armed: ""
        property int calYear: 2026
        property int calMonth: 0
        property string wifiPrompt: ""
        property string pendingWifiJoin: ""
        property bool ccEdit: false
        property string ccPage: ""
        onCcPageChanged: {
            if (!hasHardwareFor(ccPage)) {
                ccPage = "";
                return;
            }
            wifiPrompt = "";
            pendingWifiJoin = "";
            if (ccPage !== "bt") host.stopBtScan();
            if (ccPage !== "wifi") host.stopWifiScan(); else host.scanWifi();
            if (ccPage === "display") host.refreshBrightness();
        }
        onPendingWifiJoinChanged: if (pendingWifiJoin !== "") pendingWifiTimer.restart()
        Timer {
            id: pendingWifiTimer
            interval: 15000
            repeat: false
            running: ui.pendingWifiJoin !== ""
            onTriggered: {
                if (ui.pendingWifiJoin === "") return;
                var s = ui.pendingWifiJoin;
                ui.pendingWifiJoin = "";
                if (ui.pop === "wifi" || (ui.pop === "cc" && ui.ccPage === "wifi"))
                    host.setWifiError(I18n.tr("Network not found: ") + s);
            }
        }
        property var trayItem: null
        property var trayStack: []
        // Refresh app audio streams reactively when PipeWire nodes or AudioService devices change while open.
        Connections {
            target: Pipewire.nodes
            enabled: ui.pop === "vol"
            ignoreUnknownSignals: true
            function onValuesChanged() { AudioService.audioTick++; }
        }
        Connections {
            target: AudioService
            enabled: ui.pop === "vol"
            ignoreUnknownSignals: true
            function onSinkChanged() { AudioService.audioTick++; }
            function onAudioOutputsChanged() { AudioService.audioTick++; }
            function onAudioInputsChanged() { AudioService.audioTick++; }
        }
        readonly property bool toastScreen: {
            if (Quickshell.screens.length <= 1) return true;
            var fm = Hyprland.focusedMonitor;
            if (fm && fm.name) return fm.name === screenInfo.name;
            var ps = host.primaryScreen();
            return ps ? ps.name === screenInfo.name : (Quickshell.screens[0] === screenInfo);
        }
        readonly property bool appsGridShown: ui.pop === "spot" && ui.spMode === "apps"
        property bool appsGridOwned: false
        function syncAppsGridFlag(shown) {
            if (shown === appsGridOwned) return;
            appsGridOwned = shown;
            var sock = Hyprland.requestSocketPath;
            if (!sock) return;
            HyprlandRequest.requestAsync(sock,
                "eval _G.lerp_apps_grid_open = " + (shown ? "true" : "false"));
        }
        onAppsGridShownChanged: syncAppsGridFlag(appsGridShown)
        Component.onDestruction: if (appsGridOwned) syncAppsGridFlag(false)
        readonly property bool menuKeys: isMenu || pop === "tray" || pop === "ime"
        readonly property bool toastsShown: toastScreen && host.notifToasts.count > 0

        Connections {
            target: host
            function onPopoverOpened(screenName, popName) {
                if (screenName !== screenInfo.name && ui.pop !== "") ui.pop = "";
            }
            function onMenuBarFocusRequest() {
                var fm = Hyprland.focusedMonitor;
                if (fm && fm.name !== screenInfo.name && Quickshell.screens.length > 1) return;
                ui.focusMenuBar();
            }
            function onCcRequest(open) {
                if (!host.ccEnabled) {
                    if (ui.pop === "cc") ui.pop = "";
                    return;
                }
                if (!ui.toastScreen) {
                    if (ui.pop === "cc") ui.pop = "";
                    return;
                }
                if (open && ui.pop !== "cc") {
                    host.popoverOpened(screenInfo.name, "cc");
                    ui.pop = "cc";
                } else {
                    ui.pop = "";
                }
            }
            function onActiveWinChanged() { if (ui.isShellMenu) ui.menuModel = host.menuModelFor(ui.pop); }
            function onSpotRequestChanged() {
                if (!ui.toastScreen) {
                    if (ui.pop === "spot") ui.pop = "";
                    return;
                }
                var want = host.spotWant;
                if (ui.pop === "spot") {
                    if (want === "home" || want === ui.spMode) ui.pop = "";
                    else ui.spSetMode(want);
                } else {
                    ui.spReqCalm = (want === "clip" || want === "emoji");
                    ui.spReqDirect = (want !== "home");
                    ui.openPop("spot", 0);
                    if (want !== "home") ui.spSetMode(want);
                }
            }
            function onSpotQueryRequested(q) {
                if (!ui.toastScreen) {
                    if (ui.pop === "spot") ui.pop = "";
                    return;
                }
                if (ui.pop !== "spot") { ui.spReqCalm = false; ui.spReqDirect = false; ui.openPop("spot", 0); }
                ui.spDirect = false;
                ui.spMode = "home";
                if (spotWin) spotWin.setText(q);
                ui.spSetQuery(q);
                ui.spFlushQuery();
                ui.spSel = 0;
            }
            function onNotifPopRequest(open) {
                if (!ui.toastScreen) {
                    if (ui.pop === "notif") ui.pop = "";
                    return;
                }
                if (open) ui.openPop("notif", ui.width - 60); else if (ui.pop === "notif") ui.pop = "";
            }
            function onNotifPopToggleRequested() {
                if (!ui.toastScreen) {
                    if (ui.pop === "notif") ui.pop = "";
                    return;
                }
                if (ui.pop === "notif") ui.pop = "";
                else ui.openPop("notif", ui.width - 60);
            }
            function onSpotCloseAppsRequested() {
                if (ui.pop === "spot" && ui.spMode === "apps") ui.pop = "";
            }
            function onWifiJoinRequested(ssid) {
                if (!ui.toastScreen) return;
                ui.requestWifiJoin(ssid);
            }
            function onWifiNetsChanged() { ui.applyPendingWifiJoin(); }
        }

        function openTray(item, x) {
            if (!item || !item.hasMenu) return;
            if (pop === "tray" && trayItem === item) { pop = ""; return; }
            trayStack = [];
            trayItem = item;
            menuX = x; trayX = x;
            host.popoverOpened(screenInfo.name, "tray");
            pop = "tray";
        }

        function wifiPick(n) {
            if (host.wifiBusy !== "" || host.wifiDisconnecting) return;
            if (n.inUse) { host.disconnectWifi(); return; }
            if (n.secure && !n.saved) { wifiPrompt = (wifiPrompt === n.ssid) ? "" : n.ssid; return; }
            wifiPrompt = "";
            host.connectWifi(n.ssid, "");
        }
        function wifiSubmit(ssid, pw) {
            if (pw === "") { host.setWifiError(I18n.tr("Enter the password.")); return; }
            wifiPrompt = "";
            host.connectWifi(ssid, pw);
        }
        // Pending join requested by Settings waits until the scan lists the SSID.
        function applyPendingWifiJoin() {
            if (pendingWifiJoin === "") return;
            for (var i = 0; i < host.wifiNets.length; i++) {
                if (host.wifiNets[i].ssid !== pendingWifiJoin) continue;
                var n = host.wifiNets[i];
                pendingWifiJoin = "";
                if (n.inUse) return;
                if (n.secure && !n.saved) { wifiPrompt = n.ssid; return; }
                wifiPrompt = "";
                host.connectWifi(n.ssid, "");
                return;
            }
        }
        function requestWifiJoin(ssid) {
            var s = String(ssid === undefined || ssid === null ? "" : ssid).trim();
            if (s === "") return;
            if (!host.wifiPresent) return;
            if (!host.barEnabled && !host.ccEnabled) return;
            host.clearWifiError();
            host.scanWifi();
            var useCc = (!host.barEnabled || pop === "cc") && host.ccEnabled;
            if (useCc) {
                if (pop !== "cc") {
                    host.popoverOpened(screenInfo.name, "cc");
                    pop = "cc";
                }
                ccPage = "wifi";
            } else if (pop !== "wifi") {
                var wx = ui.stripRef ? ui.stripRef.wifiAnchorX() : -1;
                ui.openPop("wifi", wx >= 0 ? wx : ui.width - 60);
            }
            wifiPrompt = "";
            pendingWifiJoin = s;
            ui.applyPendingWifiJoin();
        }

        property string spMode: "home"
        property string spQuery: ""
        property string spQueryPending: ""
        property string spHoverLabel: ""
        property int spSel: 0
        property var spExpanded: ({})
        property bool clipMenu: false
        property bool spCalm: false
        property bool spReqCalm: false
        property bool spDirect: false
        property bool spReqDirect: false
        property int emCat: 0
        property bool spHover: false
        readonly property int emCols: 12
        readonly property bool spFull: spMode === "apps" || spMode === "actions" || spMode === "clip" || spMode === "emoji"
        property var spResults: spMode === "apps" ? host.appItems(spQuery, 200)
                                : (spMode === "actions" ? host.actionItems(spQuery)
                                : (spMode === "clip" ? host.clipFiltered(spQuery)
                                : (spMode === "emoji" ? host.emojiItems(spQuery, emCat)
                                : (spQuery.trim() === "" ? [] : host.homeItems(spQuery).concat(host.pluginSearchItems(spQuery))))))
        // Coalesce rapid typing before querying providers; key actions flush immediately.
        Timer {
            id: spQueryTimer
            interval: 90
            repeat: false
            onTriggered: ui.spFlushQuery()
        }
        function spFlushQuery() {
            spQueryTimer.stop();
            if (spQuery === spQueryPending) return;
            spQuery = spQueryPending;
            spSel = 0;
            armed = "";
        }
        function spSetQuery(q) {
            spQueryPending = q;
            spHoverLabel = "";
            spSel = 0;
            armed = "";
            if (q.trim() === "") { spQueryTimer.stop(); if (spQuery !== "") spQuery = ""; return; }
            spQueryTimer.restart();
        }
        function spSetMode(m) {
            spQueryTimer.stop(); spMode = m; spQuery = ""; spQueryPending = ""; spHoverLabel = ""; spSel = 0; armed = ""; clipMenu = false;
            if (spotWin) spotWin.clearInputs();
            if (m === "clip") host.clipRefresh();
            if (m === "emoji") {
                host.emojiEnsure();
                emCat = host.emojiRecent.length > 0 ? 0 : 1;
            }
            if (spotWin) spotWin.restartFocus();
        }
        // Reset after Spotlight finishes closing without grabbing focus, so the next open starts in home layout.
        function spResetClosed() {
            var curText = spotWin ? spotWin.inputText : "";
            if (spMode === "home" && !spDirect && spQuery === "" && spQueryPending === "" && curText === "" && !clipMenu && armed === "" && spHoverLabel === "") return;
            spQueryTimer.stop(); spMode = "home"; spDirect = false; spQuery = ""; spQueryPending = ""; spHoverLabel = ""; spSel = 0; spExpanded = ({}); armed = ""; clipMenu = false;
            if (spotWin) spotWin.clearInputs();
        }
        function spEscape() {
            if (clipMenu) clipMenu = false;
            else if (spotWin && spotWin.dismissModeOverlay()) return;
            else if (spQuery !== "" || spQueryPending !== "") { if (spotWin) spotWin.clearInputs(); spQueryTimer.stop(); spQuery = ""; spQueryPending = ""; }
            else if (spDirect) pop = "";
            else if (spMode !== "home") spSetMode("home");
            else pop = "";
        }
        function spMove(d) {
            var n = spResults.length;
            if (n > 0) spSel = (Math.min(spSel, n - 1) + d + n) % n;
        }
        function spActivate(i) {
            var it = spResults[i];
            if (!it) return;
            if (it.confirm === true && armed !== it.title) { armed = it.title; return; }
            pop = "";
            if (it.run) it.run();
        }
        function spEnter() {
            var n = spResults.length;
            if (n === 0) return;
            var i = Math.max(0, Math.min(spSel, n - 1));
            if (spMode === "emoji") {
                var em = spResults[i];
                if (em) { pop = ""; host.emojiPick(em); }
            } else spActivate(i);
        }
        function spKey(ev) {
            var k = ev.key;
            // Return / arrows must see the query that is in the field,
            // not the debounced one from the previous keystroke.
            if (k !== Qt.Key_Escape) ui.spFlushQuery();
            var n = spResults.length;
            if (k === Qt.Key_Escape) { spEscape(); ev.accepted = true; }
            else if (spMode === "emoji" && (k === Qt.Key_Left || k === Qt.Key_Right || k === Qt.Key_Up || k === Qt.Key_Down)) {
                var d = k === Qt.Key_Left ? -1 : (k === Qt.Key_Right ? 1 : (k === Qt.Key_Up ? -emCols : emCols));
                if (n > 0) spSel = Math.max(0, Math.min(n - 1, Math.min(spSel, n - 1) + d));
                ev.accepted = true;
            }
            else if (spMode === "emoji" && (k === Qt.Key_Tab || k === Qt.Key_Backtab)) {
                if (spQuery.trim() === "") { emCat = (emCat + (k === Qt.Key_Tab ? 1 : 9)) % 10; spSel = 0; }
                ev.accepted = true;
            }
            else if (k === Qt.Key_Down) { spMove(1); ev.accepted = true; }
            else if (k === Qt.Key_Up) { spMove(-1); ev.accepted = true; }
            else if (spMode === "clip" && k === Qt.Key_Delete) {
                if (n > 0) host.clipDelete(spResults[Math.min(spSel, n - 1)]);
                ev.accepted = true;
            }
            else if (k === Qt.Key_Return || k === Qt.Key_Enter) {
                if (spMode === "clip" && (ev.modifiers & Qt.ShiftModifier) && n > 0) {
                    var it = spResults[Math.min(spSel, n - 1)];
                    pop = "";
                    host.clipPick(it, false);       // Shift+Return: copy only, don't paste
                } else spEnter();
                ev.accepted = true;
            }
        }
        function spToggleSection(name) {
            var o = {};
            for (var k in spExpanded) o[k] = spExpanded[k];
            o[name] = !o[name];
            spExpanded = o;
        }
        readonly property bool menuLead: {
            for (var i = 0; i < menuModel.length; i++) if (menuModel[i].checked !== undefined || menuModel[i].glyph !== undefined) return true;
            return false;
        }
        function isMenuName(name) { return name === "system" || name === "app" || name.indexOf("gm:") === 0; }
        readonly property bool isMenu: isMenuName(pop)
        // The bold app title is a shell menu, or the app's own application menu (Bar.appOwnMenu).
        readonly property bool appTitleOwnMenu: pop === "app" && !!host.appOwnMenu
        readonly property bool isShellMenu: pop === "system" || (pop === "app" && !appTitleOwnMenu)
        readonly property bool isAppMenu: pop.indexOf("gm:") === 0 || appTitleOwnMenu
        readonly property var visibleMenuTitles: (host.menuTitles || []).filter(function (item) {
            return item.id === "system" ? screenBar.widgetEnabled("systemMenu")
                 : item.id === "app" ? (screenBar.widgetEnabled("workspaces") || screenBar.widgetEnabled("appMenus"))
                 : screenBar.widgetEnabled("appMenus");
        })
        // Focused app's top-level menu for a "gm:N" bar title, and the open submenus below it.
        readonly property var appMenuTop: {
            if (!isAppMenu) return null;
            var titles = host.menuTitles || [];
            for (var i = 0; i < titles.length; i++) if (titles[i].id === pop) return titles[i].item;
            return null;
        }
        property var appSubmenus: []
        function openAppSubmenu(level, item, x, y, keys) {
            item.aboutToShow();
            appSubmenus = appSubmenus.slice(0, level - 1).concat([{ item: item, x: x, y: y, keys: keys }]);
        }
        function closeAppSubmenus(depth) {
            if (appSubmenus.length > depth) appSubmenus = appSubmenus.slice(0, depth);
        }
        // Help search "show me" (HelpShowcase): the real menu path to a result, opened beside the
        // Help menu. Any key, a selection change or closing Help stops it at once.
        property var helpShowcase: null
        readonly property string helpShowcaseTop: {
            if (!helpShowcase) return "";
            var titles = visibleMenuTitles;
            for (var i = 0; i < titles.length; i++) if (titles[i].item === helpShowcase.path[0]) return titles[i].id;
            return "";
        }
        function showHelpShowcase(path) {
            if (!isAppMenu || !path || path.length < 2) { helpShowcase = null; return; }
            var titles = visibleMenuTitles, id = "";
            for (var i = 0; i < titles.length && id === ""; i++) if (titles[i].item === path[0]) id = titles[i].id;
            if (id === "") { helpShowcase = null; return; }
            var x = stripRef ? stripRef.menuTitleX(id) : -1;
            helpShowcase = { path: path, titleX: x >= 0 ? x : menuDropX, pointer: host.helpPointerStyle === "tahoe" };
        }
        function stopHelpShowcase() { helpShowcase = null; }
        Connections {
            target: MenuService.appMenu
            // Relayouts may delete open submenu entries; keep only the still-valid prefix.
            function onRevisionChanged() {
                for (var i = 0; i < ui.appSubmenus.length; i++) {
                    if (!ui.appSubmenus[i].item) { ui.closeAppSubmenus(i); return; }
                }
            }
        }
        // Menus opened from the keyboard (⌃F2 or a mnemonic) show mnemonics and hold focus.
        property bool menuKbMode: false
        function openMenuFromKeys(id) {
            var x = stripRef ? stripRef.menuTitleX(id) : -1;
            menuKbMode = true;
            if (pop === id) return;
            openPop(id, x >= 0 ? x : menuDropX);
        }
        // Alt+letter (or a letter no row claims) jumps to the app menu title with that mnemonic.
        // With Alt, titles without any mnemonic (Electron's) match on their first letter.
        function mnemonicMenu(ch, byInitial) {
            var titles = visibleMenuTitles;
            for (var i = 0; i < titles.length; i++) {
                var t = titles[i];
                if (!t.item || t.mnemonicIndex === undefined || t.mnemonicIndex < 0) continue;
                if (t.label.charAt(t.mnemonicIndex).toLowerCase() === ch) { openMenuFromKeys(t.id); return true; }
            }
            if (!byInitial) return false;
            for (var j = 0; j < titles.length; j++) {
                var u = titles[j];
                if (!u.item || u.id === "app" || (u.mnemonicIndex !== undefined && u.mnemonicIndex >= 0)) continue;
                if (String(u.label).charAt(0).toLowerCase() === ch) { openMenuFromKeys(u.id); return true; }
            }
            return false;
        }
        function focusMenuBar() {
            var titles = visibleMenuTitles;
            var target = "";
            for (var i = 0; i < titles.length && target === ""; i++) if (titles[i].item) target = titles[i].id;
            if (target === "") for (var j = 0; j < titles.length && target === ""; j++) if (titles[j].id === "app") target = "app";
            if (target === "" && titles.length > 0) target = titles[0].id;
            if (target !== "") openMenuFromKeys(target);
        }
        function stepMenu(d) {
            var titles = visibleMenuTitles;
            if (titles.length < 2) return;
            var i = -1;
            for (var k = 0; k < titles.length; k++) if (titles[k].id === pop) i = k;
            if (i < 0) return;
            var next = titles[(i + d + titles.length) % titles.length];
            if (!next || next.id === pop) return;
            var x = stripRef ? stripRef.menuTitleX(next.id) : -1;
            var kb = menuKbMode;
            openPop(next.id, x >= 0 ? x : menuDropX);
            menuKbMode = kb;
        }
        readonly property bool anyVisible: menuPop.visible || imePop.visible || appMenu0.visible || (cc && cc.visible) || (cal && cal.visible) || wifiPop.visible || btPop.visible || trayPop.visible || (notifPop && notifPop.visible) || toastArea.visible || volPop.visible || (kbPop && kbPop.visible)
        // Bottom edge of any open popover overlapping the toast column so toasts slide beneath it.
        readonly property real toastPopBottom: {
            if (pop === "" || pop === "spot") return 0;
            var items = [menuPop, imePop, appMenu0, appMenu1, appMenu2, appMenu3, appMenu4, appMenu5, appMenu6, appMenu7, cc, cal, wifiPop, trayPop, volPop, kbPop], b = 0;
            for (var i = 0; i < items.length; i++) {
                var it = items[i];
                if (!it || !it.visible) continue;
                if (it.x < toastArea.x + toastArea.width && it.x + it.width > toastArea.x)
                    b = Math.max(b, it.y + it.height);
            }
            return b;
        }
        onPopChanged: {
            if (!isMenu) menuKbMode = false;
            armed = "";
            appSubmenus = [];
            helpShowcase = null;
            wifiPrompt = "";
            pendingWifiJoin = "";
            spHoverLabel = "";
            if (pop !== "cc") { ccEdit = false; ccPage = ""; }
            var notifShown = pop === "notif";
            host.notifSetOpen(notifShown);
            if (notifShown) host.notifMarkRead();
            if (pop === "vol") AudioService.audioTick++;
            if (pop === "wifi") { host.clearWifiError(); host.scanWifi(); }
            if (pop === "bt") { host.clearBtError(); host.scanBt(); host.refreshBt(); }
            if (pop !== "bt" && !(pop === "cc" && ccPage === "bt")) host.stopBtScan();
            if (pop !== "wifi" && !(pop === "cc" && ccPage === "wifi")) host.stopWifiScan();
            if (pop === "spot") {
                spQueryTimer.stop(); spMode = "home"; spQuery = ""; spQueryPending = ""; spSel = 0; spExpanded = ({}); clipMenu = false;
                if (spotWin) {
                    spotWin.clearInputs();
                    spotWin.restartFocus();
                }
            }
        }
        function hasHardwareFor(name) {
            return (name !== "wifi" || host.wifiPresent) && (name !== "bt" || host.btPresent);
        }
        function openPop(name, x) {
            if (!hasHardwareFor(name))
                return;
            if (pop === name) {
                if (name === "cc" && ccPage !== "") { ccPage = ""; return; }
                pop = "";
                return;
            }
            if (name === "spot") {
                spCalm = spReqCalm; spReqCalm = false;
                spDirect = spReqDirect; spReqDirect = false;
            }
            menuX = x;
            if (isMenuName(name)) menuDropX = x;
            if (isMenuName(name)) host.refreshActive();
            if (isMenuName(name)) menuModel = host.menuModelFor(name);
            if (name === "cal") { var d = new Date(); calYear = d.getFullYear(); calMonth = d.getMonth(); }
            if (name === "kb") KeyboardLayoutService.refresh();
            if (name === "ime") host.refreshIme();
            if (name !== "") host.popoverOpened(screenInfo.name, name);
            pop = name;
        }
        function hoverPop(name, x) {
            if (!isMenu || name === pop) return;
            menuX = x; menuDropX = x;
            menuModel = host.menuModelFor(name);
            pop = name;
        }
        function calCells() {
            var first = new Date(calYear, calMonth, 1);
            var off = (first.getDay() - (host.weekStartsMonday ? 1 : 0) + 7) % 7;
            var today = new Date(), out = [];
            for (var i = 0; i < 42; i++) {
                var d = new Date(calYear, calMonth, 1 - off + i);
                out.push({ n: d.getDate(), cur: d.getMonth() === calMonth,
                           today: d.getFullYear() === today.getFullYear() && d.getMonth() === today.getMonth() && d.getDate() === today.getDate() });
            }
            return out;
        }
        function shiftMonth(delta) {
            var d = new Date(calYear, calMonth + delta, 1);
            calYear = d.getFullYear(); calMonth = d.getMonth();
        }
        readonly property var calData: { host.currentDate; return calLoader.active ? calCells() : []; }

        VolumePopover { id: volPop; host: win.host; panel: ui; barPal: pal }
        PopoverLoader {
            id: kbPopLoader
            wantOpen: ui.pop === "kb"
            unloadMs: 30000
            sourceComponent: Component { KeyboardPopover { host: win.host; panel: ui; barPal: pal } }
        }

        // Target-bound masks avoid updating the Wayland input region mid-animation.
        component PopoverMask: Item {
            property var target: null
            readonly property bool active: !!(target && target.visible)
            readonly property real ps: win.barPopupScale
            width: active ? Math.ceil(target.width * ps) : 0
            height: active ? Math.ceil(target.height * ps) : 0
            x: active ? Math.round(target.x + target.width - width) : 0
            y: active ? Math.round(target.y) : 0
        }
        Item {
            id: toastMask
            readonly property real topY: Math.min(toastArea.y, toastArea.targetY)
            readonly property real botY: Math.max(toastArea.y, toastArea.targetY) + toastArea.height
            x: toastArea.x
            y: Math.floor(topY)
            width: toastArea.visible ? toastArea.width : 0
            height: toastArea.visible ? Math.ceil(Math.max(0, botY - topY)) : 0
        }
        Item {
            id: notifMask
            readonly property var np: ui.notifPop
            readonly property bool active: !!(np && np.visible)
            x: active ? Math.round(np.dstX) : 0
            y: active ? Math.round(np.dstY) : 0
            width: active ? Math.ceil(ui.width - np.dstX) : 0
            height: active ? Math.ceil(Math.max(np.fullH, np.targetH) * np.ps) : 0
        }
        PopoverMask { id: ccMask; target: ui.cc }
        PopoverMask { id: calMask; target: ui.cal }
        NotificationToasts { id: toastArea; host: win.host; panel: ui; barPal: pal }
        PopoverLoader {
            id: notifPopLoader
            wantOpen: ui.pop === "notif"
            unloadMs: 30000
            sourceComponent: Component { NotificationCenter { host: win.host; panel: ui; barPal: pal } }
        }
        MenuPopover { id: menuPop; host: win.host; panel: ui; barPal: panelPal }
        ImePopover { id: imePop; host: win.host; panel: ui; barPal: panelPal }
        AppMenuPopover { id: appMenu0; host: win.host; panel: ui; barPal: panelPal; level: 0 }
        AppMenuPopover { id: appMenu1; host: win.host; panel: ui; barPal: panelPal; level: 1; parentLevel: appMenu0 }
        AppMenuPopover { id: appMenu2; host: win.host; panel: ui; barPal: panelPal; level: 2; parentLevel: appMenu1 }
        AppMenuPopover { id: appMenu3; host: win.host; panel: ui; barPal: panelPal; level: 3; parentLevel: appMenu2 }
        AppMenuPopover { id: appMenu4; host: win.host; panel: ui; barPal: panelPal; level: 4; parentLevel: appMenu3 }
        AppMenuPopover { id: appMenu5; host: win.host; panel: ui; barPal: panelPal; level: 5; parentLevel: appMenu4 }
        AppMenuPopover { id: appMenu6; host: win.host; panel: ui; barPal: panelPal; level: 6; parentLevel: appMenu5 }
        AppMenuPopover { id: appMenu7; host: win.host; panel: ui; barPal: panelPal; level: 7; parentLevel: appMenu6 }
        HelpShowcase {
            id: helpShow
            host: win.host
            panel: ui
            barPal: panelPal
            showcase: ui.helpShowcase
            helpMenu: appMenu0
            onActivate: item => {
                ui.pop = "";
                if (item && item.enabled) item.activate();
            }
        }
        HelpPointer {
            z: 12
            host: win.host
            active: helpShow.pointing
            itemLeft: helpShow.target ? helpShow.target.x : 0
            itemRight: helpShow.target ? helpShow.target.x + helpShow.target.width * helpShow.target.s : 0
            itemMidY: helpShow.target ? helpShow.target.markMidY : 0
            screenWidth: ui.width
            avoid: helpShow.helpRect
        }
        TrayMenuPopover { id: trayPop; host: win.host; panel: ui; barPal: panelPal }
        WifiPopover { id: wifiPop; host: win.host; panel: ui; barPal: pal }
        BluetoothPopover { id: btPop; host: win.host; panel: ui; barPal: pal }
        PopoverLoader {
            id: calLoader
            wantOpen: ui.pop === "cal"
            unloadMs: 30000
            sourceComponent: Component { CalendarPopover { host: win.host; panel: ui; barPal: pal } }
        }
        PopoverLoader {
            id: ccLoader
            wantOpen: ui.pop === "cc"
            unloadMs: 30000
            sourceComponent: Component { ControlCenter { host: win.host; panel: ui; barPal: ccPal } }
        }
    }
}
