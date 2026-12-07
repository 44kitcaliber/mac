import QtQuick
import UI
import Quickshell
import LerpCore
import "components"
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import LerpFiles
import LerpSystem
import "components/DockCycle.js" as DockCycle
import "components/DockSmartHide.js" as DockSmartHide
import "components/DockStackSort.js" as DockStackSort

Scope {
    id: root

    property var hub: null
    property bool dockEnabled: true
    property bool settingsEnabled: true
    property bool desktopIcons: true
    property int desktopIconSize: 64
    // Desktop context menu style (components/desktop/DesktopContextMenu.qml): "lerp" | "tahoe".
    property string desktopMenuStyle: "lerp"
    property var bar: hub ? hub.bar : null
    readonly property string userName: XdgDirs.userName

    readonly property var displays: DisplayService.displays
    readonly property var monList: DisplayService.monList
    readonly property var pendingOut: DisplayService.pendingOut
    readonly property var pendingPrev: DisplayService.pendingPrev
    readonly property var pendingMode: DisplayService.pendingMode
    readonly property var pendingScale: DisplayService.pendingOut !== "" ? DisplayService.pendingScale : 0
    readonly property var revertLeft: DisplayService.revertLeft
    readonly property var monitorPrimary: DisplayService.monitorPrimary

    function saveDisplays() { DisplayService.save(); }
    function refreshMons() { DisplayService.refresh(); }
    function modeOf(m) { return DisplayService.modeOf(m); }
    function applyMode(out, mode) { DisplayService.applyMode(out, mode); }
    function tryMode(out, mode) { DisplayService.tryMode(out, mode); }
    function tryPosition(out, pos) { DisplayService.tryPosition(out, pos); }
    function tryScale(out, scale) { DisplayService.tryScale(out, scale); }
    function setScale(out, scale) { DisplayService.setScale(out, scale); }
    function keepMode() { DisplayService.keepMode(); }
    function revertMode() { DisplayService.revertMode(); }
    function applySavedModes() { DisplayService.applySavedModes(); }
    function setPrimary(name) { DisplayService.setPrimary(name); }

    readonly property var dockCfgCache: ({})

    function dockForScreen(name) { return dockCfgFor(name); }

    function dockCfgFor(name) {
        var gen = Settings.generation;
        if (root.dockCfgCache._gen !== gen) {
            for (var ck in root.dockCfgCache) delete root.dockCfgCache[ck];
            root.dockCfgCache._gen = gen;
        }
        var key = String(name || "");
        if (root.dockCfgCache[key] === undefined) {
            var raw = Settings.forScreen("dock", key);
            root.dockCfgCache[key] = (raw && typeof raw === "object") ? raw : ({});
        }
        var base = root.dockCfgCache[key], eff = ({});
        for (var k in base) eff[k] = base[k];
        if (root.litePolicy) { eff.desktopIcons = false; eff.showThumbs = false; eff.windowCapture = false; }
        if (Settings.glass && Settings.glass.reduceTransparency === true) eff.windowCapture = false;
        if (root.reduceMotionPolicy) { eff.magnificationEnabled = false; eff.bounceOnLaunch = false; }
        return eff;
    }

    readonly property bool previewHold: hub ? !!hub.previewHold : false

    function setAppearance(mode) { AppearanceService.setAppearance(mode); }

    function setLook(k, v) { root[k] = v; var o = {}; o[k] = v; Settings.patch("bar", o); }

    property string monitor: ""
    property int iconSize: 52
    property real magnification: 1.7
    property int spacing: 6
    // Dock style: a DockStyle source per category plus the Custom values. Written by Settings only,
    // so they are read from the store but never saved back from here.
    property string styleShader: "lerp"
    property string styleTint: "lerp"
    property string styleRim: "lerp"
    property string styleGeometry: "lerp"
    property real customBlur: 6
    property real customThickness: 55
    property real customBezel: 17
    property real customDispersion: 0
    property string customProfile: "squircle"
    property real customTint: -1
    property string customTintColor: ""
    property real customSaturation: 1.06
    property real customVeil: 0
    property real customGrain: 0
    property real customRim: 1
    property real customOutline: 0
    property real customHighlight: 0
    property bool customMenuBorder: false
    property int customPadH: 10
    property int customPadTop: 10
    property int customPadBottom: 10
    // Padding follows the geometry source: fixed for Lerp, scaled from the icon for WacOS and Tahoe.
    readonly property var padSpec: DockStyle.pads(DockStyle.sourceOf(root, "geometry"), iconSize, root)
    readonly property int hPad: padSpec.h
    readonly property int topPad: padSpec.top
    readonly property int bottomPad: padSpec.bottom
    property int cornerRadius: 18
    readonly property real uiS: bar ? bar.uiScale : 1
    property int margin: 6
    readonly property bool darkMode: AppearanceService.darkMode
    readonly property bool dockDark: root.darkMode
    readonly property string appearanceMode: AppearanceService.appearanceMode

    property string dockStyle: "blur"
    readonly property real glassRim: GlassPolicy.rim
    readonly property real glassGrain: GlassPolicy.grain
    readonly property real glassLiquid: GlassPolicy.liquid
    readonly property real glassOpacity: GlassPolicy.opacity
    property real glassBlur: 5
    property bool glassDebug: false
    readonly property string wallpaperPath: WallpaperService.wallpaperPath

    property string hideMode: "smart"
    // Compositor edge reveal over full-screen apps (off | dwell | doubleBump); core HyprConfigService applies it.
    property string fullscreenReveal: "dwell"
    property bool showTrash: true
    property string fontFamily: "Inter"
    readonly property string boldFontFamily: hub && hub.boldFontFamily ? hub.boldFontFamily : "Open Runde Semibold"

    function fontForWeight(weight, regularFamily) { return Theme.fontForWeight(weight, regularFamily); }

    property bool magnificationEnabled: true
    property bool showLabels: true
    property bool showIndicators: true
    property bool bounceOnLaunch: true
    property bool showThumbs: true
    // macOS: open windows stay in their app's icon and get a tile only while minimized.
    property bool thumbsMinimizedOnly: true
    property bool windowCapture: true
    property int hideDelay: 450

    property color accent: "#0A84FF"
    property bool iconTint: false
    property string iconTintColor: "#0a84ff"
    property real iconTintStrength: 1.0

    readonly property var tintChoices: [
        { name: "Blue", c: "#0a84ff" }, { name: "Purple", c: "#bf5af2" }, { name: "Pink", c: "#ff375f" }, { name: "Red", c: "#ff453a" },
        { name: "Orange", c: "#ff9f0a" }, { name: "Yellow", c: "#ffd60a" }, { name: "Green", c: "#30d158" }, { name: "Teal", c: "#40c8e0" },
        { name: "Graphite", c: "#8e8e93" }, { name: "White", c: "#ffffff" }, { name: "Black", c: "#1c1c1e" }
    ]

    readonly property var defaultPinned: [
        "org.gnome.Nautilus", "org.kde.dolphin", "thunar", "firefox", "zen", "chromium", "google-chrome",
        "kitty", "com.mitchellh.ghostty", "Alacritty", "foot", "code", "discord", "spotify", "steam", "obsidian"
    ]
    property var pinned: defaultPinned
    property var pinnedFolders: []
    property var stackSort: ({})
    // Per-folder "View content as" (DockStackSort.VIEWS); a folder left on Automatic has no key.
    property var stackViewAs: ({})
    property bool writingPins: false
    property bool pinReloadPending: false

    readonly property real effMag: (magnificationEnabled && !root.reduceMotionPolicy) ? magnification : 1
    readonly property real labelK: Math.max(0.7, Math.min(2.2, iconSize / 52))
    readonly property int bgHeight: iconSize + topPad + bottomPad
    readonly property int sepWidth: 9
    readonly property real magRadius: (iconSize + spacing) * 2.6
    readonly property int menuRoom: 300
    readonly property int windowHeight: Math.ceil((margin + bgHeight + iconSize * (effMag - 1) + 72 + menuRoom) / 4) * 4
    readonly property string configDir: Paths.config("lerp/dock")

    readonly property var dockPluginItems: Plugins.dockItems
    readonly property bool hasDockPlugins: !!(dockPluginItems && dockPluginItems.length > 0)
    readonly property int dockPluginSpacing: Math.max(2, Math.round(spacing / 2))
    readonly property real dockPluginsWidth: hasDockPlugins ? dockPluginItems.length * iconSize + (dockPluginItems.length - 1) * dockPluginSpacing : 0
    readonly property real dockPluginsRoom: hasDockPlugins ? dockPluginsWidth + spacing : 0

    property var launching: ({})
    readonly property int leaveMs: 340
    property int rebuildTick: 0
    property var items: []
    property string itemsSig: ""
    property var dockAppPrefix: []
    property var dockAppTail: []
    property var dockWins: ({})
    property var winOwner: ({})
    property var dockDropRects: ({})
    property bool pinDragActive: false
    property string pinDragScreen: ""
    property real pinDragX: 0
    property var pinDragEntry: null
    property var pinDropIndexes: ({})
    property bool pinDropCommit: false
    property bool pinDropFull: false

    Timer { id: pinDropFullTimer; interval: 320; repeat: false; onTriggered: root.pinDropFull = false }

    function openPrefs(pane) {
        if (!settingsEnabled) return;
        Surfaces.openSettings(pane || "general");
    }

    function togglePrefs(pane) {
        if (!settingsEnabled) return;
        if (pane === undefined || pane === "") { Surfaces.toggleSettings(); return; }
        Surfaces.openSettings(pane);
    }

    function pinKey(v) { return String(v || "").replace(/\.desktop$/i, "").toLowerCase(); }

    function dedupePins(list) {
        var out = [], seen = ({}), arr = Array.isArray(list) ? list : [];
        for (var i = 0; i < arr.length; i++) {
            var raw = String(arr[i] || "");
            if (!raw) continue;
            var k = pinKey(raw);
            if (seen[k]) continue;
            seen[k] = true; out.push(raw);
        }
        return out;
    }

    function pinEntry(id) {
        if (!id) return null;
        var e = DesktopEntries.byId(String(id).replace(/\.desktop$/i, ""));
        if (e) return e;
        var key = pinKey(id), vals = DesktopEntries.applications ? DesktopEntries.applications.values : [];
        for (var i = 0; i < vals.length; i++) if (vals[i] && pinKey(vals[i].id) === key) return vals[i];
        return null;
    }

    function canonicalPins(list) {
        var out = [], arr = Array.isArray(list) ? list : [];
        for (var i = 0; i < arr.length; i++) {
            var raw = String(arr[i] || "");
            if (raw === "") continue;
            if (pinKey(raw) === "__apps") { out.push("__apps"); continue; }
            var e = pinEntry(raw);
            out.push(e && e.id ? e.id : raw);
        }
        return dedupePins(out);
    }

    function persistPins(list) {
        var out = canonicalPins(list);
        var json = JSON.stringify(out, null, 2);
        pinned = out;
        writingPins = true;
        pinWriteTimer.restart();
        store.setText(json);
        rebuild();
    }

    function resetPins() { persistPins(defaultPinned); }

    function isPinned(id) {
        if (!id) return false;
        var target = pinKey(id), arr = Array.isArray(pinned) ? pinned : [];
        for (var i = 0; i < arr.length; i++) if (pinKey(arr[i]) === target) return true;
        return false;
    }

    function togglePin(item) {
        if (!item) return;
        var key = item.key !== undefined ? item.key : item.id;
        var id = (item.entry && item.entry.id) ? item.entry.id : item.id;
        var target = pinKey(key), arr = Array.isArray(pinned) ? pinned : [], out = [], found = false;
        for (var i = 0; i < arr.length; i++) {
            if (pinKey(arr[i]) === target) { found = true; continue; }
            out.push(arr[i]);
        }
        if (!found && id) out.push(id);
        persistPins(out);
    }

    function setDockDropRect(name, rect) {
        var next = ({});
        for (var k in dockDropRects) next[k] = dockDropRects[k];
        if (rect) next[name || ""] = rect; else delete next[name || ""];
        dockDropRects = next;
    }

    function canPinAt(name, x, y) {
        var r = dockDropRects ? dockDropRects[name || ""] : null;
        return r ? (x >= r.x && x <= r.x + r.width && y >= r.y && y <= r.y + r.height) : false;
    }

    function pinApp(entry, at) {
        if (!entry || !entry.id) return false;
        var target = pinKey(entry.id), out = Array.isArray(pinned) ? pinned.slice() : [], have = false;
        for (var i = 0; i < out.length; i++) if (pinKey(out[i]) === target) { have = true; break; }
        if (!have) {
            var pos = (at === undefined || at === null) ? out.length : Math.max(0, Math.min(out.length, at));
            out.splice(pos, 0, entry.id);
            persistPins(out);
        }
        return true;
    }

    function beginPinDrag(screenName, globalX, entry) { pinDragActive = true; pinDragScreen = screenName || ""; pinDragX = globalX; pinDragEntry = entry; }
    function updatePinDrag(screenName, globalX) { if (pinDragActive && pinDragScreen === screenName) pinDragX = globalX; }
    function setPinDropIndex(screenName, idx) { var next = pinDropIndexes; next[screenName] = idx; pinDropIndexes = next; }

    function dropPin(screenName) {
        if (!pinDragActive || pinDragScreen !== screenName) return false;
        var at = pinDropIndexes[screenName], entry = pinDragEntry;
        pinDropCommit = true; pinDropFull = true; pinDropFullTimer.restart();
        pinDragActive = false; pinDragScreen = ""; pinDragX = 0; pinDragEntry = null;
        var ok = entry ? pinApp(entry, at) : false;
        rebuild(); pinDropCommit = false;
        return ok;
    }

    function clearPinDrag(defer) { pinDropCommit = defer === true; pinDragActive = false; pinDragScreen = ""; pinDragX = 0; pinDragEntry = null; }

    function launchDesktopEntry(entry) {
        if (!entry) return;
        if (entry.execute) { entry.execute(); return; }
        var cmd = entry.command || [];
        if (cmd.length > 0) {
            var argv = [];
            for (var i = 0; i < cmd.length; i++) {
                var tok = String(cmd[i]);
                if (/^%[fFuUick]$/.test(tok)) continue;
                tok = tok.replace(/%[fFuUick]/g, "").trim();
                if (tok) argv.push(tok);
            }
            if (argv.length > 0) { Quickshell.execDetached(argv); return; }
        }
        if (entry.id) Quickshell.execDetached(["gtk-launch", entry.id]);
    }

    function raiseWindow(tl) {
        if (!tl) return;
        var h = hyprFor(tl), addr = h && h.address ? String(h.address) : "";
        if (addr && h.workspace && h.workspace.name === "special:minimized") {
            if (addr.indexOf("0x") !== 0) addr = "0x" + addr;
            Quickshell.execDetached([Paths.bin("dock-app-click"), addr]);
            return;
        }
        if (tl.activate) { tl.activate(); return; }
        if (addr) {
            if (addr.indexOf("0x") !== 0) addr = "0x" + addr;
            Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({ window = \"address:" + addr + "\" })"]);
        }
    }

    function springApp(item, screenName) {
        if (!item) return;
        if (item.kind === "win") {
            if (item.tl) raiseWindow(item.tl);
            return;
        }
        var de = item;
        if (item.kind === "app") {
            if (item.special) return;
            var wins = orderWindows(windowsFor(item.key), screenName);
            if (wins.length > 0) {
                var target = wins[0];
                if (target.activated && wins.length > 1) {
                    for (var i = 1; i < wins.length; i++) {
                        if (wins[i] && !wins[i].activated) { target = wins[i]; break; }
                    }
                }
                raiseWindow(target);
                return;
            }
            de = lookup(item.entry && item.entry.id ? item.entry.id : item.key) || item.entry;
            if (!de) {
                if (item.key) Quickshell.execDetached(["gtk-launch", item.key]);
                return;
            }
        }
        var k = pinKey(de.id || item.key || de);
        if (k) {
            var next = ({});
            for (var lk in launching) next[lk] = launching[lk];
            next[k] = Date.now(); launching = next; pruneTimer.restart();
        }
        launchDesktopEntry(de);
    }

    function openDroppedFiles(entry, urls) {
        if (!entry) return;
        var de = entry;
        if (entry.kind === "app") {
            if (entry.special) return;
            de = lookup(entry.entry && entry.entry.id ? entry.entry.id : entry.key) || entry.entry;
        } else if (entry.kind === "win") {
            de = entry.tl ? lookup(appOf(entry.tl)) : null;
        }
        if (!de) return;
        var paths = [], arr = urlArray(urls);
        for (var i = 0; i < arr.length; i++) { var p = urlToPath(arr[i]); if (p) paths.push(p); }
        if (paths.length === 0) { launchDesktopEntry(de); return; }
        var cmd = de.command || [];
        if (cmd && cmd.length > 0) {
            var argv = [], substituted = false;
            for (var j = 0; j < cmd.length; j++) {
                var tok = String(cmd[j]);
                if (tok === "%f" || tok === "%u") { argv.push(paths[0]); substituted = true; }
                else if (tok === "%F" || tok === "%U") { for (var pi = 0; pi < paths.length; pi++) argv.push(paths[pi]); substituted = true; }
                else if (tok === "%i" || tok === "%c" || tok === "%k") continue;
                else if (tok.indexOf("%") >= 0) {
                    var rep = tok.replace(/%[fFuU]/g, paths[0]).replace(/%[ick]/g, "");
                    if (rep) argv.push(rep);
                    if (/%[fFuU]/.test(tok)) substituted = true;
                } else argv.push(tok);
            }
            if (!substituted) for (var pk = 0; pk < paths.length; pk++) argv.push(paths[pk]);
            if (argv.length > 0) { Quickshell.execDetached(argv); return; }
        }
        if (de.id) {
            var args = ["gtk-launch", de.id];
            for (var a = 0; a < paths.length; a++) args.push(paths[a]);
            Quickshell.execDetached(args);
        }
    }

    function reorderPinned(source, from, to) {
        if (to === undefined) { to = from; from = source; source = items; }
        var vis = [];
        for (var i = 0; i < source.length; i++) {
            var it = source[i];
            if (it && it.kind === "app" && it.pinned && (!it.special || it.special === "apps")) vis.push(it);
            else break;
        }
        if (from < 0) return;
        if (from >= vis.length) {
            var ai = source[from];
            if (!ai || ai.special !== "apps") return;
            vis.splice(Math.max(0, Math.min(to, vis.length)), 0, ai);
        } else {
            vis.splice(Math.max(0, Math.min(to, vis.length)), 0, vis.splice(from, 1)[0]);
        }
        var out = [], have = ({});
        for (var v = 0; v < vis.length; v++) { out.push(vis[v].special === "apps" ? "__apps" : vis[v].entry.id); have[pinKey(vis[v].key)] = true; }
        for (var p = 0; p < pinned.length; p++) if (!have[pinKey(pinned[p])]) out.push(pinned[p]);
        persistPins(dedupePins(out));
    }

    function resetAppsSlot() {
        var out = [];
        for (var i = 0; i < pinned.length; i++) if (pinKey(pinned[i]) !== "__apps") out.push(pinned[i]);
        persistPins(out);
    }

    Timer {
        id: pinWriteTimer; interval: 1000; repeat: false
        onTriggered: { root.writingPins = false; if (root.pinReloadPending) { root.pinReloadPending = false; pinReloadSoon.restart(); } }
    }
    Timer { id: pinReloadSoon; interval: 60; repeat: false; onTriggered: store.reload() }

    function resetSettings() {
        dockEnabled = true; settingsEnabled = true; desktopIcons = true; desktopIconSize = 64;
        monitor = ""; iconSize = 52; magnification = 1.7; magnificationEnabled = true;
        spacing = 6; margin = 6; cornerRadius = 18; accent = "#0A84FF"; fontFamily = "Inter";
        hideMode = "smart"; fullscreenReveal = "dwell"; hideDelay = 450; showTrash = true; showLabels = true;
        showIndicators = true; bounceOnLaunch = true; showThumbs = true; thumbsMinimizedOnly = true; windowCapture = true;
        iconTint = false; iconTintColor = "#0a84ff"; iconTintStrength = 1.0; pinnedFolders = []; stackSort = ({}); stackViewAs = ({});

        if (bar) {
            bar.resetSettings();
            WallpaperService.appearance = "auto"; bar.notifSetDnd(false); DesktopToolsService.setNightOn(false); bar.setKeepAwake(false);
        }
        Settings.patch("bar", {
            uiSounds: true, lockArtBackground: true,
            lockClockStyle: "glass", lockClockFont: "rounded", lockClockWeight: 680,
            lockClockMaterial: "glass", lockClockIntensity: 0.6, lockClockDate: "long",
            gamingMode: false, gamingAuto: true,
            kbRepeatRate: 35, kbRepeatDelay: 250, mouseSens: 0, mouseNatural: false,
            tpNatural: true, tpTap: true, tpDwt: true, tpScroll: 0.7,
            tpClickfinger: true, tpTapAndDrag: true, tpDragLock: 0,
            tpThreeFingerDrag: false, tpDisableOnMouse: false,
            tpSwipeDistance: 700, tpSwipeInvert: false, tpThreeFingerTap: "middle",
            tpGestureSpaces: true, tpGestureMissionControl: true, tpGestureAppExpose: true,
            tpGestureSwitcher: true, tpGestureVolume: true, tpGestureAppsGrid: true,
            tpGestureShowDesktop: true, tpGestureNotifications: true
        });
        Quickshell.execDetached(["rm", "-f", Paths.config("lerp/lock/settings.json")]);
        Settings.reset("glass");
        Settings.patch("dock", { styleShader: "lerp", styleTint: "lerp", styleRim: "lerp", styleGeometry: "lerp", desktopMenuStyle: "lerp" });
        saveSettings();
    }

    readonly property string settingsSig: [
        dockEnabled, settingsEnabled, desktopIcons, desktopIconSize, iconSize, magnification, magnificationEnabled,
        spacing, margin, cornerRadius, String(accent), fontFamily, hideMode, fullscreenReveal, hideDelay, monitor, showTrash,
        showLabels, showIndicators, bounceOnLaunch, showThumbs, thumbsMinimizedOnly, windowCapture, iconTint, iconTintColor,
        iconTintStrength, JSON.stringify(pinnedFolders), JSON.stringify(stackSort), JSON.stringify(stackViewAs)
    ].join("|")

    onSettingsSigChanged: if (settingsReady && !applyingStore) saveTimer.restart()
    onShowTrashChanged: { rebuild(); if (showTrash) trashCheck(); }
    onPinnedFoldersChanged: { probePinnedPaths(); rebuild(); if (settingsReady && !applyingStore) saveTimer.restart(); }
    onShowThumbsChanged: rebuild()
    onThumbsMinimizedOnlyChanged: rebuild()
    onWindowCaptureChanged: rebuild()

    property bool settingsReady: false
    property bool applyingStore: false

    function saveSettings() {
        var o = {
            dockEnabled: dockEnabled, settingsEnabled: settingsEnabled, desktopIcons: desktopIcons, desktopIconSize: desktopIconSize,
            iconSize: iconSize, magnification: magnification, magnificationEnabled: magnificationEnabled, spacing: spacing,
            margin: margin, cornerRadius: cornerRadius, accent: String(accent), fontFamily: fontFamily, hideMode: hideMode, fullscreenReveal: fullscreenReveal,
            hideDelay: hideDelay, monitor: monitor, showTrash: showTrash, showLabels: showLabels, showIndicators: showIndicators,
            bounceOnLaunch: bounceOnLaunch, showThumbs: showThumbs, thumbsMinimizedOnly: thumbsMinimizedOnly,
            windowCapture: windowCapture, iconTint: iconTint,
            iconTintColor: iconTintColor, iconTintStrength: iconTintStrength, pinnedFolders: pinnedFolders,
            stackSort: stackSort, stackViewAs: stackViewAs
        };
        Settings.patch("dock", o);
    }

    function applySettings(o) {
        if (!o || typeof o !== "object") return;
        var keys = [
            "dockEnabled", "settingsEnabled", "desktopIcons", "desktopIconSize", "iconSize", "magnification",
            "magnificationEnabled", "spacing", "margin", "cornerRadius", "accent", "fontFamily", "hideMode", "fullscreenReveal",
            "hideDelay", "monitor", "showTrash", "showLabels", "showIndicators", "bounceOnLaunch", "showThumbs",
            "thumbsMinimizedOnly", "windowCapture", "iconTint", "iconTintColor", "iconTintStrength", "pinnedFolders", "stackSort", "stackViewAs",
            "styleShader", "styleTint", "styleRim", "styleGeometry", "desktopMenuStyle", "customBlur", "customThickness", "customBezel",
            "customDispersion", "customProfile", "customTint", "customTintColor", "customSaturation", "customVeil",
            "customGrain", "customRim", "customOutline", "customHighlight", "customMenuBorder", "customPadH",
            "customPadTop", "customPadBottom"
        ];
        for (var i = 0; i < keys.length; i++) {
            var k = keys[i];
            if (o[k] !== undefined) { try { root[k] = k === "pinnedFolders" ? root.expandPaths(o[k]) : o[k]; } catch (err) {} }
        }
    }

    // config.example.json ships "$HOME/Downloads" literally; expand $HOME / ~ so the stack can list it.
    function expandPath(p) {
        var home = String(Quickshell.env("HOME") || "");
        return String(p || "").replace(/^~(?=\/|$)/, home).replace(/^\$\{?HOME\}?(?=\/|$)/, home);
    }
    function expandPaths(arr) {
        var out = [], a = Array.isArray(arr) ? arr : [];
        for (var i = 0; i < a.length; i++) { var p = expandPath(a[i]); if (p !== "" && out.indexOf(p) < 0) out.push(p); }
        return out;
    }

    function applyGlass() {
        var g = (Settings.glass && typeof Settings.glass === "object") ? Settings.glass : ({});
        var m = GlassPolicy.mode;
        root.dockStyle = m === "liquid" ? "liquid" : (m === "frost" ? "blur" : "off");
        root.glassBlur = (g.blur !== undefined) ? g.blur : 5;
        root.glassDebug = g.debug === true;
    }

    function loadSettings() {
        if (!Settings.ready || root.settingsReady) return;
        root.applyFromStore(); root.settingsReady = true;
        if (root.dockStyle !== "off") root.startGlass();
    }

    readonly property bool litePolicy: Settings.bar ? Settings.bar.profile === "lite" : false
    readonly property bool reduceMotionPolicy: Settings.bar ? Settings.bar.reduceMotion === true : false
    readonly property bool capturePolicy: !root.litePolicy && !(Settings.glass && Settings.glass.reduceTransparency === true)

    function applyFromStore() {
        root.applyingStore = true; root.applySettings(Settings.dock); root.applyGlass();
        root.applyingStore = false; root.rebuild();
    }

    Connections {
        target: Settings
        function onGenerationChanged() {
            if (!root.settingsReady) return; if (saveTimer.running) { saveTimer.stop(); root.saveSettings(); } root.applyFromStore();
            root.refreshClients();
        }
    }

    Timer { id: loadTimer; interval: 0; repeat: false; running: true; onTriggered: root.loadSettings() }
    Timer { id: saveTimer; interval: 400; repeat: false; onTriggered: root.saveSettings() }

    readonly property string appsIconPath: Paths.asset("apps-dock.svg")
    readonly property string logoPath: Paths.asset("lerp-logo.svg")

    function isShellApp(appId) { return appId === "org.quickshell"; }

    function lookup(appId) { return AppHelpers.lookup(appId); }

    function keyOf(appId) { var e = lookup(appId); return (e ? e.id : appId).toLowerCase(); }

    property var winIdList: []
    property int winIdNext: 1

    function winIdFor(tl) {
        for (var i = 0; i < winIdList.length; i++) if (winIdList[i].tl === tl) return winIdList[i].id;
        var id = winIdNext++; winIdList.push({ tl: tl, id: id, born: Date.now() });
        return id;
    }

    function winAge(tl) {
        for (var i = 0; i < winIdList.length; i++) if (winIdList[i].tl === tl) return Date.now() - winIdList[i].born;
        return 0;
    }

    Timer { id: youngWin; interval: 250; repeat: false; onTriggered: root.rebuild() }

    property var minSeq: ({})
    property int minSeqNext: 0

    // hyprlerp minimizes in place (foreign-toplevel state); stock Hyprland parks windows on special:minimized.
    function isMinimized(tl, ipc) {
        if (tl && tl.minimized === true) return true;
        return !!(ipc && ipc.workspace && ipc.workspace.name === "special:minimized");
    }

    Instantiator {
        model: ToplevelManager.toplevels
        delegate: Connections {
            required property var modelData
            target: modelData
            function onMinimizedChanged() { minimizedSoon.restart(); }
        }
    }
    Timer { id: minimizedSoon; interval: 60; repeat: false; onTriggered: root.rebuild() }

    function iconSrc(icon, logicalPx) {
        var px = Math.max(16, Math.round((logicalPx || iconSize) * uiS));
        if (icon) {
            var s = Icons.appSrc(icon, px);
            if (s) return s;
            if (icon === "view-app-grid" && appsIconPath) return appsIconPath;
        }
        return Icons.src("application-x-executable", px) || "image://icon/application-x-executable";
    }

    function cellIconSrc(it, logicalPx) {
        if (!it) return iconSrc("", logicalPx);
        if (it.special === "trash") return iconSrc(root.trashFull ? "user-trash-full" : "user-trash", logicalPx);
        return it.iconPath ? it.iconPath : iconSrc(it.icon, logicalPx);
    }

    readonly property bool trashFull: Trash.full
    function trashCheck() { Trash.refresh(); }
    function emptyTrash() { if (Trash.empty()) AppHelpers.playSound("trash", 0.8, "empty_trash"); }
    function trashDroppedUrls(urls) {
        var paths = [], arr = urlArray(urls);
        for (var i = 0; i < arr.length; i++) {
            var p = urlToPath(arr[i]);
            if (p !== "" && paths.indexOf(p) < 0) paths.push(p);
        }
        if (paths.length === 0) return false;
        Trash.trash(paths);
        trashCheck();
        AppHelpers.playSound("trash", 0.7);
        return true;
    }

    // Files dropped on a Dock folder: moved in when on the same filesystem (as macOS does), copied
    // otherwise. Never overwrites; a clash gets a " 2", " 3" ... suffix. Drops are accepted as
    // CopyAction, so the drag source never deletes anything itself.
    Process {
        id: folderDropProc
        property string dest: ""
        onExited: if (root.stackPath === dest) root.loadStack(dest)
    }
    function dropIntoFolder(folder, urls) {
        var dest = expandPath(folder), arr = urlArray(urls), paths = [];
        if (dest === "") return false;
        for (var i = 0; i < arr.length; i++) {
            var p = urlToPath(arr[i]);
            if (p !== "" && p !== dest && paths.indexOf(p) < 0) paths.push(p);
        }
        if (paths.length === 0) return false;
        folderDropProc.running = false;
        folderDropProc.dest = dest;
        folderDropProc.command = ["sh", "-c",
            'd=$1; shift; [ -d "$d" ] || exit 1; dev=$(stat -Lc %d -- "$d"); '
            + 'for s; do [ -e "$s" ] || [ -L "$s" ] || continue; case "$s" in "$d"|"$d"/*/*) ;; "$d"/*) continue;; esac; '
            + 'n=${s##*/}; b=$n; e=; case "$n" in ?*.*) b=${n%.*}; e=.${n##*.};; esac; '
            + 't="$d/$n"; i=2; while [ -e "$t" ] || [ -L "$t" ]; do t="$d/$b $i$e"; i=$((i+1)); done; '
            + 'if [ "$(stat -c %d -- "$s")" = "$dev" ]; then mv -n -- "$s" "$t"; else cp -a -n -- "$s" "$t"; fi; done',
            "sh", dest].concat(paths);
        folderDropProc.running = true;
        return true;
    }

    property int windowTick: 0
    Timer { id: tickDebounce; interval: 120; repeat: false; onTriggered: root.windowTick++ }

    function appOf(tl) {
        return tl ? (tl.appId || "") : "";
    }

    function hyprFor(tl) {
        if (!tl || !Hyprland.toplevels) return null;
        var list = Hyprland.toplevels.values || [];
        for (var i = 0; i < list.length; i++) if (list[i] && list[i].wayland === tl) return list[i];
        return null;
    }

    function isMinimizedTl(tl) {
        var h = hyprFor(tl);
        return isMinimized(tl, h ? h.lastIpcObject : null);
    }

    // True when a window minimized on this monitor gets its own tile (Settings: previews for minimized windows).
    function minimizeTilesOn(name) {
        if (root.litePolicy) return false;
        var c = dockCfgFor(name) || ({});
        if (c.showThumbs === false) return false;
        return c.thumbsMinimizedOnly !== undefined ? c.thumbsMinimizedOnly !== false : root.thumbsMinimizedOnly;
    }

    function windowsFor(key) {
        var k = keyOf(key);
        if (!k || !ToplevelManager.toplevels) return [];
        var out = [], tls = ToplevelManager.toplevels.values || [];
        for (var i = 0; i < tls.length; i++) if (tls[i] && keyOf(appOf(tls[i])) === k) out.push(tls[i]);
        return out;
    }

    function focusOrToggleWindow(tl) {
        if (!tl) return;
        var h = hyprFor(tl), addr = h && h.address ? String(h.address) : "";
        if (addr) {
            if (addr.indexOf("0x") !== 0) addr = "0x" + addr;
            Quickshell.execDetached([Paths.bin("dock-app-click"), addr]);
        } else if (tl.activate) tl.activate();
    }

    function activate(item, forceNew, screenName) {
        if (!item) return;
        if (item.kind === "win") { if (item.tl) focusOrToggleWindow(item.tl); return; }
        if (item.special === "apps") { if (bar && bar.spotOpen) bar.spotOpen("apps"); return; }
        if (item.special === "trash") { AppHelpers.openInFileManager("trash:///"); return; }
        if (item.kind === "folder") { Surfaces.openFiles(item.path); return; }
        if (item.kind === "file") { openPinnedFile(item.path); return; }

        if (!forceNew) {
            var inApp = windowsFor(item.key);
            var wins = orderWindows(inApp, screenName);
            if (wins.length > 0) {
                var current = -1;
                for (var ci = 0; ci < inApp.length; ci++) if (inApp[ci] && inApp[ci].activated) { current = ci; break; }
                if (inApp.length > 1 && current >= 0) {
                    var nextWin = inApp[(current + 1) % inApp.length], hn = hyprFor(nextWin);
                    if (hn) { Quickshell.execDetached(["sh", Paths.bin("dock-app-click"), item.key || "", "0x" + String(hn.address).replace(/^0x/, "")]); return; }
                    if (nextWin.activate) { nextWin.activate(); return; }
                }
                var hw = hyprFor(wins[0]);
                if (hw) { Quickshell.execDetached(["sh", Paths.bin("dock-app-click"), item.key || "", "0x" + String(hw.address).replace(/^0x/, "")]); return; }
                wins[0].activate();
                return;
            }
        }

        var next = ({});
        for (var lk in launching) next[lk] = launching[lk];
        next[item.key] = Date.now(); launching = next; pruneTimer.restart();

        var fresh = lookup(item.entry && item.entry.id ? item.entry.id : item.key) || item.entry;
        if (fresh) launchDesktopEntry(fresh);
        else if (item.key) Quickshell.execDetached(["gtk-launch", item.key]);
    }

    function menuFor(item, screenName) {
        var m = [];
        if (!item) return m;
        var prefsEntry = { kind: "item", label: I18n.tr("Settings\u2026"), run: function () { root.openPrefs(); } };
        if (item.kind === "folder") {
            m = m.concat(stackOptionsMenu(item.path));
            m.push({ kind: "sep" });
            m.push({ kind: "item", label: I18n.tr("Open"), run: function () { Surfaces.openFiles(item.path); } });
            m.push({ kind: "item", label: I18n.tr("Remove from Dock"), run: function () { root.unpinFolder(item.path); } });
            m.push({ kind: "sep" }); m.push(prefsEntry); return m;
        }
        if (item.kind === "file") {
            m.push({ kind: "item", label: I18n.tr("Open"), run: function () { root.openPinnedFile(item.path); } });
            m.push({ kind: "item", label: I18n.tr("Show in Files"), run: function () { Surfaces.openFiles(item.path.replace(/\/[^\/]*$/, "") || "/"); } });
            m.push({ kind: "item", label: I18n.tr("Remove from Dock"), run: function () { root.unpinFolder(item.path); } });
            m.push({ kind: "sep" }); m.push(prefsEntry); return m;
        }
        if (item.kind === "win") {
            m.push({ kind: "item", label: I18n.tr("Show"), run: function () { activate(item, false, screenName); } });
            m.push({ kind: "item", label: I18n.tr("Close"), run: function () {
                var t = item.tl; if (!t) return;
                if (root.hub) root.hub.closeQuietly(function () { if (t) t.close(); }); else t.close();
            } });
            m.push({ kind: "sep" }); m.push(prefsEntry); return m;
        }
        if (item.special === "apps") {
            m.push({ kind: "item", label: I18n.tr("Open"), run: function () { activate(item, false, screenName); } });
            if (item.pinned) m.push({ kind: "item", label: I18n.tr("Reset Position"), run: function () { resetAppsSlot(); } });
            m.push({ kind: "sep" }); m.push(prefsEntry); return m;
        }
        if (item.special === "trash") {
            m.push({ kind: "item", label: I18n.tr("Open"), run: function () { activate(item, false, screenName); } });
            m.push({ kind: "item", label: I18n.tr("Empty Trash"), confirm: true, disabled: !trashFull, run: function () { root.emptyTrash(); } });
            m.push({ kind: "sep" }); m.push(prefsEntry); return m;
        }

        var wins = orderWindows(windowsFor(item.key), screenName);
        if (wins.length > 0) {
            for (var i = 0; i < wins.length && i < 8; i++) {
                (function (w) {
                    var title = (w.title && w.title.length > 0) ? w.title : item.name;
                    m.push({ kind: "item", label: (w.activated ? "\u2713  " : "") + title, run: function () { w.activate(); } });
                })(wins[i]);
            }
            m.push({ kind: "sep" });
        }
        if (item.entry) {
            m.push({ kind: "item", label: item.pinned ? I18n.tr("Remove from Dock") : I18n.tr("Keep in Dock"), run: function () { togglePin(item); } });
            m.push({ kind: "item", label: wins.length > 0 ? I18n.tr("New Window") : I18n.tr("Open"), run: function () { activate(item, true, screenName); } });
        }
        if (wins.length > 0) {
            m.push({ kind: "sep" });
            m.push({ kind: "item", label: I18n.tr("Quit"), run: function () {
                var ws = windowsFor(item.key);
                var closeAll = function () { for (var j = 0; j < ws.length; j++) { try { if (ws[j]) ws[j].close(); } catch (err) {} } };
                if (root.hub) root.hub.closeQuietly(closeAll); else closeAll();
            } });
        }
        m.push({ kind: "sep" }); m.push(prefsEntry);
        return m;
    }

    function monitorSnapshot(name) {
        var list = Array.isArray(monData) ? monData : [];
        for (var i = 0; i < list.length; i++) if (list[i] && list[i].name === name) return list[i];
        return null;
    }

    function screenForName(name) {
        var list = Quickshell.screens || [];
        for (var i = 0; i < list.length; i++) if (list[i] && list[i].name === name) return list[i];
        return null;
    }

    function previewWorkspaceId(name) {
        var scr = screenForName(name);
        if (scr && Hyprland.monitorFor) {
            var hm = Hyprland.monitorFor(scr);
            if (hm && hm.activeWorkspace && hm.activeWorkspace.id !== undefined) return hm.activeWorkspace.id;
        }
        var snap = monitorSnapshot(name);
        return (snap && snap.activeWorkspace && snap.activeWorkspace.id !== undefined) ? snap.activeWorkspace.id : -1;
    }

    function activeWorkspaceIds(name) {
        var ids = [], scr = screenForName(name);
        if (scr && Hyprland.monitorFor) {
            var hm = Hyprland.monitorFor(scr);
            if (hm) {
                if (hm.activeWorkspace && hm.activeWorkspace.id > 0) ids.push(hm.activeWorkspace.id);
                if (hm.specialWorkspace && hm.specialWorkspace.id > 0 && ids.indexOf(hm.specialWorkspace.id) < 0) ids.push(hm.specialWorkspace.id);
            }
        }
        var snap = monitorSnapshot(name);
        if (snap) {
            if (snap.activeWorkspace && snap.activeWorkspace.id > 0 && ids.indexOf(snap.activeWorkspace.id) < 0) ids.push(snap.activeWorkspace.id);
            if (snap.specialWorkspace && snap.specialWorkspace.id > 0 && ids.indexOf(snap.specialWorkspace.id) < 0) ids.push(snap.specialWorkspace.id);
        }
        return ids;
    }

    function workspaceIdOf(tl) {
        var h = hyprFor(tl), ws = h && h.lastIpcObject ? h.lastIpcObject.workspace : null;
        return (ws && ws.id !== undefined) ? ws.id : -1;
    }

    function monitorNameOf(tl) {
        var wsId = workspaceIdOf(tl);
        if (wsId > 0 && winOwner && winOwner[wsId] !== undefined) return winOwner[wsId];
        var h = hyprFor(tl);
        if (h && h.monitor && h.monitor.name) return h.monitor.name;
        var monId = h && h.lastIpcObject ? h.lastIpcObject.monitor : undefined;
        if (monId !== undefined) {
            var list = Array.isArray(monData) ? monData : [];
            for (var i = 0; i < list.length; i++) if (list[i] && list[i].id === monId) return list[i].name || "";
        }
        return "";
    }

    function orderWindows(wins, screenName) {
        if (!Array.isArray(wins) || wins.length <= 1) return wins ? wins.slice() : [];
        var wsIds = screenName ? activeWorkspaceIds(screenName) : [], copy = wins.slice();
        copy.sort(function(a, b) {
            var aWs = wsIds.indexOf(workspaceIdOf(a)) >= 0 ? 1 : 0, bWs = wsIds.indexOf(workspaceIdOf(b)) >= 0 ? 1 : 0;
            if (aWs !== bWs) return bWs - aWs;
            var aMon = (screenName && monitorNameOf(a) === screenName) ? 1 : 0, bMon = (screenName && monitorNameOf(b) === screenName) ? 1 : 0;
            if (aMon !== bMon) return bMon - aMon;
            return ((b && b.activated) ? 1 : 0) - ((a && a.activated) ? 1 : 0);
        });
        return copy;
    }

    function preferredWindow(key, screenName) {
        var wins = orderWindows(windowsFor(key), screenName);
        return wins.length > 0 ? wins[0] : null;
    }

    property var wheelAcc: DockCycle.wheelState()

    function wheelCycle(item, ev, screenName) {
        if (!item || !item.key || item.special || (item.kind !== "app" && item.kind !== "win")) return false;
        var stepRes = DockCycle.wheelStep(wheelAcc, DockCycle.wheelUnits(ev), Date.now());
        wheelAcc = stepRes.state;
        var wins = windowsFor(item.key);
        if (!stepRes.steps || wins.length < 2) return false;
        var addrs = [], byAddr = ({}), active = "";
        for (var i = 0; i < wins.length; i++) {
            var h = hyprFor(wins[i]);
            if (!h) continue;
            var a = "0x" + String(h.address).replace(/^0x/i, "").toLowerCase();
            addrs.push(a); byAddr[a] = h;
            if (wins[i].activated) active = a;
        }
        var target = DockCycle.cycleTarget(addrs, active, stepRes.steps);
        if (!target) return false;
        var ipc = byAddr[target].lastIpcObject, sel = 'window = "address:' + target + '"';
        if (ipc && ipc.minimized === true) {
            Hyprland.dispatch('hl.dsp.window.minimize({ action = "unset", ' + sel + ' })');
            Hyprland.dispatch('hl.dsp.focus({ ' + sel + ' })');
        } else if (ipc && ipc.workspace && ipc.workspace.name === "special:minimized") {
            var ws = previewWorkspaceId(screenName);
            if (ws !== null && ws >= 0) Hyprland.dispatch('hl.dsp.window.move({ workspace = ' + ws + ', follow = true, ' + sel + ' })');
        } else {
            Hyprland.dispatch('hl.dsp.focus({ ' + sel + ' })');
        }
        return true;
    }

    signal stackRequest(string path)
    property string stackPath: ""
    property var stackFiles: []
    // Every visible entry of the folder; stackFiles keeps the first DockStackSort.LIMIT of them.
    property int stackTotal: 0
    // False from a fresh load until its listing arrives, so the stack opens (and picks its view) once.
    property bool stackReady: false

    Process {
        id: stackProc
        property bool keep: false
        stdout: StdioCollector {
            onStreamFinished: {
                var all = DockStackSort.parse(text);
                var out = [], files = DockStackSort.sorted(all, DockStackSort.modeOf(root.stackSort, root.stackPath));
                // The open stack re-reads every second: unchanged entries keep their icon (no new lookup or thumbnail request).
                var known = ({});
                if (stackProc.keep) for (var k = 0; k < root.stackFiles.length; k++) known[root.stackFiles[k].path] = root.stackFiles[k];
                for (var i = 0; i < files.length; i++) {
                    var p = root.stackPath + "/" + files[i].name, old = known[p];
                    var icon = old && old.mtime === files[i].mtime && old.isDir === files[i].isDir ? old.icon : root.stackIconFor(p, files[i].isDir);
                    out.push({ name: files[i].name, path: p, isDir: files[i].isDir, mtime: files[i].mtime, icon: icon });
                }
                root.stackTotal = all.length;
                root.stackReady = true;
                // A re-read of an open stack keeps the same array when nothing changed, so the fan does not redraw.
                if (stackProc.keep && root.sameStack(out, root.stackFiles)) return;
                root.stackFiles = out;
            }
        }
    }

    // One sub-folder listing at a time for the List view's folder submenus; a newer request replaces
    // an unfinished one (its callback is dropped).
    Process {
        id: subProc
        property string path: ""
        property var done: null
        stdout: StdioCollector {
            onStreamFinished: {
                var cb = subProc.done;
                subProc.done = null;
                if (cb) cb(DockStackSort.sorted(DockStackSort.parse(text), DockStackSort.modeOf(root.stackSort, subProc.path), root.listMenuMax));
            }
        }
    }

    function sameStack(a, b) {
        if (!b || a.length !== b.length) return false;
        for (var i = 0; i < a.length; i++)
            if (a[i].path !== b[i].path || a[i].mtime !== b[i].mtime) return false;
        return true;
    }

    // A folder gets its place icon; a file its freedesktop thumbnail (requested when missing), else its type icon.
    function stackIconFor(p, isDir) {
        if (isDir) return folderIconFor(p);
        var o = PathInfo.info(p);
        if (o.thumb) return o.thumb;
        PathInfo.requestThumbnail(p);
        return typeIcon(o.icon, o.genericIcon);
    }

    function stackThumbReady(path, thumb) {
        var hit = false, next = [];
        for (var i = 0; i < stackFiles.length; i++) {
            var e = stackFiles[i];
            if (e.path === path) {
                hit = true;
                next.push({ name: e.name, path: e.path, isDir: e.isDir, mtime: e.mtime, icon: thumb });
            } else {
                next.push(e);
            }
        }
        if (hit) stackFiles = next;
    }

    // Lists a folder as `stat` lines (DockStackSort.parse); an empty folder prints nothing and succeeds.
    readonly property string stackListScript: 'for f in "$1"/*; do [ -e "$f" ] && exec stat -L --printf "%F\\t%W\\t%Y\\t%n\\n" -- "$1"/*; done; exit 0'

    // keep: re-read the open stack (a download finished or a file went away) without clearing it first.
    function loadStack(path, keep) {
        path = expandPath(path);
        if (!path) return;
        if (keep === true && stackProc.running) return;
        stackProc.keep = keep === true && path === stackPath;
        if (!stackProc.keep) { stackFiles = []; stackTotal = 0; stackReady = false; }
        stackPath = path; stackProc.running = false;
        stackProc.command = ["sh", "-c", stackListScript, "sh", path];
        stackProc.running = true;
    }

    function openStackEntry(e) {
        if (!e) return;
        if (e.isDir) Surfaces.openFiles(e.path);
        else DesktopToolsService.openPath(e.path);
    }

    // The menu of one file in an open stack (right-click), as Finder's item menu.
    function stackEntryMenu(e) {
        var m = [];
        if (!e) return m;
        var parent = e.path.replace(/\/[^\/]*$/, "") || "/";
        m.push({ kind: "item", label: I18n.tr("Open"), run: function () { root.openStackEntry(e); } });
        m.push({ kind: "item", label: I18n.tr("Show in Enclosing Folder"), run: function () { Surfaces.openFiles(parent); } });
        m.push({ kind: "sep" });
        m.push({ kind: "item", label: I18n.tr("Move to Trash"), keepOpen: true, run: function () {
            Trash.trash([e.path]);
            root.trashCheck();
            AppHelpers.playSound("trash", 0.7);
            root.loadStack(root.stackPath, true);
        } });
        m.push({ kind: "sep" });
        m.push({ kind: "item", label: I18n.tr("Copy") + " \u201C" + e.name + "\u201D", run: function () {
            Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | wl-copy", "sh", e.path]);
        } });
        return m;
    }

    // "Sort by" and "View content as" submenus of a folder tile (also the List view's Options).
    function stackOptionsMenu(path) {
        var sortNow = DockStackSort.modeOf(root.stackSort, path), viewNow = DockStackSort.viewOf(root.stackViewAs, path);
        var sorts = [], views = [];
        DockStackSort.MODES.forEach(function (mode) {
            sorts.push({ kind: "item", label: (mode === sortNow ? "\u2713  " : "") + I18n.tr(DockStackSort.LABELS[mode]), run: function () { root.setStackSort(path, mode); } });
        });
        DockStackSort.VIEWS.forEach(function (v) {
            views.push({ kind: "item", label: (v === viewNow ? "\u2713  " : "") + I18n.tr(DockStackSort.VIEW_LABELS[v]), run: function () { root.setStackViewAs(path, v); } });
        });
        return [
            { kind: "item", label: I18n.tr("Sort by"), children: sorts },
            { kind: "item", label: I18n.tr("View content as"), children: views }
        ];
    }

    function stackViewOf(path) { return DockStackSort.viewOf(root.stackViewAs, expandPath(path)); }

    function setStackViewAs(path, v) {
        if (DockStackSort.VIEWS.indexOf(v) < 0) return;
        var next = ({});
        for (var k in stackViewAs) if (k !== path) next[k] = stackViewAs[k];
        if (v !== DockStackSort.DEFAULT_VIEW) next[path] = v;
        stackViewAs = next;
    }

    // A theme icon's URL, or "" when the icon theme has none (callers draw their own fallback).
    function themeIconSrc(name, logicalPx) { return Icons.src(name, logicalPx || iconSize); }

    function menuIconSrc(icon) {
        var s = String(icon || "");
        return s.charAt(0) === "/" ? "file://" + s : iconSrc(s, 16);
    }

    // List view (Tahoe: the folder as a Dock menu): its files, folders as submenus, then Options and
    // Open in Files. Long folders are cut at listMenuMax with a "N More in Files" row.
    readonly property int listMenuMax: 40
    readonly property int listMenuDepth: 3
    function stackListMenu(path) {
        var m = [];
        if (!stackReady || stackPath !== path) {
            m.push({ kind: "item", label: I18n.tr("Loading\u2026"), disabled: true });
        } else {
            m = listMenuEntries(stackFiles.slice(0, listMenuMax), 1);
            if (stackTotal > listMenuMax) m.push(moreInFilesEntry(path, stackTotal - listMenuMax));
            if (stackFiles.length === 0) m.push({ kind: "item", label: I18n.tr("Empty Folder"), disabled: true });
        }
        m.push({ kind: "sep" });
        m.push({ kind: "item", label: I18n.tr("Options"), children: stackOptionsMenu(path) });
        m.push({ kind: "item", label: I18n.tr("Open in Files"), run: function () { Surfaces.openFiles(path); } });
        return m;
    }

    function moreInFilesEntry(path, n) {
        return { kind: "item", label: n === 1 ? I18n.tr("1 More in Files") : I18n.tr("%1 More in Files").arg(n), run: function () { Surfaces.openFiles(path); } };
    }

    // entries: {name, path, isDir, icon?}. A folder above listMenuDepth opens a lazily listed submenu.
    function listMenuEntries(entries, depth) {
        var m = [];
        entries.forEach(function (e) {
            var icon = e.icon !== undefined ? e.icon : (e.isDir ? folderIconFor(e.path) : listTypeIcon(e.path));
            var row = { kind: "item", label: e.name, icon: menuIconSrc(icon), run: function () { root.openStackEntry(e); } };
            if (e.isDir && depth < listMenuDepth) row.children = function (done) { root.listSubmenu(e.path, depth + 1, done); };
            m.push(row);
        });
        return m;
    }

    // Type icon without a thumbnail request: submenus may list many files nobody looks at twice.
    function listTypeIcon(p) {
        var o = PathInfo.info(p);
        return o.thumb ? o.thumb : typeIcon(o.icon, o.genericIcon);
    }

    function listSubmenu(path, depth, done) {
        subProc.running = false;
        subProc.path = path;
        subProc.done = function (files) {
            var entries = files.map(function (f) { return { name: f.name, path: path + "/" + f.name, isDir: f.isDir }; });
            var m = listMenuEntries(entries, depth);
            if (m.length === 0) m.push({ kind: "item", label: I18n.tr("Empty Folder"), disabled: true });
            m.push({ kind: "sep" });
            m.push({ kind: "item", label: I18n.tr("Open in Files"), run: function () { Surfaces.openFiles(path); } });
            done(m);
        };
        subProc.command = ["sh", "-c", stackListScript, "sh", path];
        subProc.running = true;
    }

    function setStackSort(path, mode) {
        if (DockStackSort.MODES.indexOf(mode) < 0) return;
        var next = ({});
        for (var k in stackSort) if (k !== path) next[k] = stackSort[k];
        if (mode !== DockStackSort.DEFAULT_MODE) next[path] = mode;
        stackSort = next;
        if (stackPath === path) loadStack(path);
    }

    function pinFolder(p) {
        p = expandPath(p);
        if (p !== "" && pinnedFolders.indexOf(p) < 0) pinnedFolders = pinnedFolders.concat([p]);
    }

    // DragEvent.urls is a QList<QUrl> sequence: array-like, but Array.isArray() is false for it.
    function urlArray(urls) {
        if (!urls) return [];
        if (Array.isArray(urls)) return urls;
        var out = [], n = Number(urls.length) || 0;
        for (var i = 0; i < n; i++) out.push(urls[i]);
        return out;
    }

    function urlToPath(u) {
        var s = String(u || "");
        if (s.indexOf("file://") !== 0) return "";
        s = s.substring(7);
        try { s = decodeURIComponent(s); } catch (e) {}
        return s.length > 1 ? s.replace(/\/+$/, "") : s;
    }

    function pinDroppedUrls(urls, at) {
        var add = [], pinnedAny = false, arr = urlArray(urls);
        for (var i = 0; i < arr.length; i++) {
            var p = urlToPath(arr[i]);
            if (p === "") continue;
            if (/\.desktop$/i.test(p)) { var e = pinEntry(p.split("/").pop()); if (e) { pinApp(e); pinnedAny = true; continue; } }
            if (pinnedFolders.indexOf(p) < 0 && add.indexOf(p) < 0) add.push(p);
        }
        if (add.length > 0) {
            var out = pinnedFolders.slice(), pos = (at === undefined || at === null || at < 0) ? out.length : Math.min(out.length, at);
            Array.prototype.splice.apply(out, [pos, 0].concat(add));
            pinnedFolders = out; pinnedAny = true;
        }
        return pinnedAny;
    }

    function openPinnedFile(p) { if (p) Quickshell.execDetached(["xdg-open", String(p)]); }

    property var pinnedPathInfo: ({})
    function beginDropCommit() { pinDropCommit = true; pinDropFull = true; pinDropFullTimer.restart(); }
    function endDropCommit() { rebuild(); pinDropCommit = false; }

    function folderIconFor(p) {
        var clean = String(p || "").replace(/\/+$/, "");
        if (clean === "") return "folder";
        var home = String(Quickshell.env("HOME") || "").replace(/\/+$/, "");
        if (home !== "" && clean === home) return "user-home";
        var base = clean.split("/").pop().toLowerCase();
        if (base === "downloads") return "folder-downloads";
        if (base === "documents") return "folder-documents";
        if (base === "desktop") return "user-desktop";
        if (base === "pictures" || base === "images") return "folder-pictures";
        if (base === "music") return "folder-music";
        if (base === "videos" || base === "movies") return "folder-videos";
        if (base === "public") return "folder-publicshare";
        if (base === "templates") return "folder-templates";
        if (base === "applications") return "folder-applications";
        return "folder";
    }

    function describePath(p) {
        var o = PathInfo.info(p);
        if (o.kind === "f" && !o.thumb) PathInfo.requestThumbnail(p);
        return { kind: o.kind, icon: o.kind !== "f" ? folderIconFor(p) : (o.thumb ? o.thumb : typeIcon(o.icon, o.genericIcon)) };
    }

    function probePinnedPaths() {
        var info = ({});
        for (var i = 0; i < pinnedFolders.length; i++) info[pinnedFolders[i]] = describePath(pinnedFolders[i]);
        pinnedPathInfo = info;
    }

    function probeDragUrls(urls) {
        var m = ({});
        for (var k in pinnedPathInfo) m[k] = pinnedPathInfo[k];
        for (var i = 0; i < urls.length; i++) { var p = urlToPath(urls[i]); if (p !== "") m[p] = describePath(p); }
        pinnedPathInfo = m;
    }

    function typeIcon(icon, generic) { return icon || generic || "text-x-generic"; }

    Connections {
        target: PathInfo
        function onThumbnailReady(path, thumb) {
            root.stackThumbReady(path, thumb);
            if (!root.pinnedPathInfo[path]) return;
            var next = ({});
            for (var k in root.pinnedPathInfo) next[k] = root.pinnedPathInfo[k];
            next[path] = { kind: "f", icon: thumb };
            root.pinnedPathInfo = next; root.rebuild();
        }
    }

    function unpinFolder(p) {
        if (!p) return;
        if (stackSort[p] !== undefined) setStackSort(p, DockStackSort.DEFAULT_MODE);
        if (stackViewAs[p] !== undefined) setStackViewAs(p, DockStackSort.DEFAULT_VIEW);
        var clean = String(p).replace(/\/+$/, "") || "/", arr = Array.isArray(pinnedFolders) ? pinnedFolders : [], out = [];
        for (var i = 0; i < arr.length; i++) {
            var c = String(arr[i]).replace(/\/+$/, "") || "/";
            if (c !== clean && arr[i] !== p) out.push(arr[i]);
        }
        pinnedFolders = out; rebuild();
    }

    FolderPicker {
        id: folderPick
        onPicked: p => root.pinFolder(p)
    }

    function pickFolderToPin(cb) { folderPick.pick(cb); }

    function rebuild() {
        var tls = ToplevelManager.toplevels ? ToplevelManager.toplevels.values : [];
        var running = ({}), runOrder = [];
        for (var ti = 0; ti < tls.length; ti++) {
            var appId = appOf(tls[ti]);
            if (!appId) continue;
            var rk = keyOf(appId);
            if (!running[rk]) { running[rk] = true; runOrder.push({ key: rk, appId: appId }); }
        }

        var nextLaunching = ({}), now = Date.now(), launchingChanged = false;
        for (var lk in launching) {
            if (!running[lk] && now - launching[lk] < 8000) nextLaunching[lk] = launching[lk];
            else launchingChanged = true;
        }
        if (launchingChanged) launching = nextLaunching;

        var prefix = [], seen = ({}), seenPin = ({});
        var appsItem = { kind: "app", key: "__apps", name: I18n.tr("Apps"), icon: "view-app-grid", entry: null, running: false, pinned: false, special: "apps" };
        var appsPlaced = false;
        for (var pi = 0; pi < pinned.length; pi++) {
            if (pinKey(pinned[pi]) === "__apps") {
                if (!appsPlaced) { appsItem.pinned = true; prefix.push(appsItem); appsPlaced = true; }
                continue;
            }
            var entry = pinEntry(pinned[pi]);
            if (!entry) continue;
            var ek = entry.id.toLowerCase(), pk = pinKey(entry.id);
            if (seenPin[pk]) continue;
            seenPin[pk] = true; seen[ek] = true;
            prefix.push({ kind: "app", key: ek, appId: entry.id, name: entry.name, icon: entry.icon, entry: entry, running: !!running[ek], pinned: true });
        }

        var extras = [];
        for (var ri = 0; ri < runOrder.length; ri++) if (!seen[runOrder[ri].key]) extras.push(runOrder[ri]);
        if (extras.length > 0 && prefix.length > 0) prefix.push({ kind: "sep", key: "sep:run" });
        for (var xi = 0; xi < extras.length; xi++) {
            var e2 = lookup(extras[xi].appId), own = isShellApp(extras[xi].appId);
            prefix.push({
                kind: "app", key: extras[xi].key, appId: e2 ? e2.id : extras[xi].appId,
                name: own ? "Lerp" : (e2 ? e2.name : extras[xi].appId),
                icon: own ? logoPath : (e2 ? e2.icon : extras[xi].appId.toLowerCase()),
                entry: e2, running: true, pinned: false
            });
        }

        var screens = Quickshell.screens || [], owner = ({}), winsByMon = ({}), cfgByMon = ({});
        for (var si = 0; si < screens.length; si++) {
            var nm = screens[si] ? screens[si].name : "";
            if (!nm) continue;
            winsByMon[nm] = []; cfgByMon[nm] = root.dockCfgFor(nm);
            var wid = root.previewWorkspaceId(nm);
            if (wid !== null && wid >= 0 && owner[wid] === undefined) owner[wid] = nm;
        }
        winOwner = owner;

        var nextMinSeq = ({});
        for (var wIdx = 0; wIdx < tls.length; wIdx++) {
            var tl = tls[wIdx];
            if (!tl || !tl.appId) continue;
            // Assigned before the workspace filter so the young-window gate means "just opened".
            var winId = winIdFor(tl);
            var tlHypr = hyprFor(tl), tlIpc = tlHypr ? tlHypr.lastIpcObject : null;
            var wsObj = tlIpc ? tlIpc.workspace : null;
            var minimized = isMinimized(tl, tlIpc);
            if (minimized) nextMinSeq[winId] = minSeq[winId] !== undefined ? minSeq[winId] : ++minSeqNext;
            // Minimized tiles stay on their monitor's Dock (or the only Dock) whatever workspace is shown.
            var monName = (wsObj && wsObj.id !== undefined) ? owner[wsObj.id] : undefined;
            if (minimized) monName = root.monitor !== "" ? root.monitor : (monName !== undefined ? monName : monitorNameOf(tl));
            if (monName === undefined || winsByMon[monName] === undefined) continue;
            var monCfg = cfgByMon[monName] || ({});
            if (root.litePolicy || monCfg.showThumbs === false) continue;
            var minOnly = monCfg.thumbsMinimizedOnly !== undefined ? monCfg.thumbsMinimizedOnly !== false : root.thumbsMinimizedOnly;
            if (minOnly ? !minimized : !(wsObj && owner[wsObj.id] === monName)) continue;
            // Without capture a tile would only repeat a pinned app's icon; a minimized tile still says which window is down.
            if (!minOnly && (!root.capturePolicy || monCfg.windowCapture === false) && seen[keyOf(appOf(tl))]) continue;
            var e3 = lookup(appOf(tl));
            if (winAge(tl) < 200) { if (!youngWin.running) youngWin.start(); continue; }
            var own3 = isShellApp(tl.appId);
            winsByMon[monName].push({
                kind: "win", key: "win:" + winId, tl: tl, name: own3 ? (tl.title || "Lerp") : (e3 ? e3.name : tl.appId),
                icon: own3 ? logoPath : (e3 ? e3.icon : tl.appId.toLowerCase()), entry: null, running: false, pinned: false,
                order: minOnly ? nextMinSeq[winId] : 0, at: wIdx
            });
        }
        minSeq = nextMinSeq;
        // Minimized tiles line up in minimize order, newest next to the Trash.
        for (var wm in winsByMon) winsByMon[wm].sort(function (a, b) { return (a.order - b.order) || (a.at - b.at); });
        // Keep ids for every live toplevel, not just the ones shown: a window that comes back
        // into view (workspace switch) must reuse its key, or it re-enters young and pops in late.
        var keep = [];
        for (var ki = 0; ki < winIdList.length; ki++) if (tls.indexOf(winIdList[ki].tl) >= 0) keep.push(winIdList[ki]);
        winIdList = keep;

        var tail = [];
        for (var pf = 0; pf < pinnedFolders.length; pf++) {
            var fp = pinnedFolders[pf], pInfo = pinnedPathInfo[fp], isFile = !!pInfo && pInfo.kind === "f";
            tail.push({
                kind: isFile ? "file" : "folder", key: "folder:" + fp, path: fp, name: fp.split("/").pop(),
                icon: isFile ? pInfo.icon : folderIconFor(fp), entry: null, running: false, pinned: true, tail: true
            });
        }
        if (!appsPlaced) { appsItem.tail = true; tail.push(appsItem); }
        if (showTrash) tail.push({ kind: "app", key: "__trash", name: "Trash", icon: "user-trash", entry: null, running: false, pinned: true, special: "trash", tail: true });

        dockAppPrefix = prefix; dockAppTail = tail; dockWins = winsByMon;

        var appParts = prefix.concat(tail), appSig = [];
        for (var ai = 0; ai < appParts.length; ai++) {
            var it = appParts[ai];
            appSig.push(it.kind + ":" + (it.key || "") + ":" + it.running + ":" + (it.pinned ? "P" : "") + ":" + (it.icon || ""));
        }
        var nextSig = appSig.join("|");
        if (nextSig !== itemsSig) { itemsSig = nextSig; items = appParts; }
        rebuildTick++;
    }

    readonly property string glassState: bar ? bar.glassState : "idle"
    readonly property bool nativeActive: GlassPolicy.nativeLiquid && !(bar && bar.gaming)
    readonly property bool frostActive: GlassPolicy.mode === "frost" && glassState === "ready" && !(bar && bar.gaming)
    readonly property url glassShaderUrl: bar ? bar.glassShaderUrl : Paths.fileUrl(Paths.config("lerp/liquidglass.frag.qsb"))

    Binding { target: GlassPolicy; property: "shaderReady"; value: root.glassState === "ready" }
    Binding { target: GlassPolicy; property: "shaderUrl"; value: root.glassShaderUrl }

    onDockStyleChanged: if (dockStyle !== "off") startGlass()

    function startGlass() {
        if (GlassPolicy.mode === "none") return;
        if (bar && bar.startGlass) bar.startGlass();
        refreshBusy();
    }

    readonly property var glassClients: hub ? hub.glassClients : []

    property var busyMonitors: ({})
    property var monData: []
    property string monText: ""
    onMonDataChanged: rebuild()

    function refreshBusy() {
        var mt = HyprlandRequest.request(Hyprland.requestSocketPath, "j/monitors");
        // Reassign only on change: every Hyprland event lands here, and a fresh array rebuilt the Dock each time.
        if (mt !== root.monText) {
            root.monText = mt;
            try { root.monData = JSON.parse(mt); } catch (err) { root.monData = []; }
        }
        root.refreshClients();
    }

    // Last `j/clients` reply; `windowplacement` events patch it in place between refreshes.
    property var clientCache: []
    function refreshClients() {
        var ct = HyprlandRequest.request(Hyprland.requestSocketPath, "j/clients");
        try { root.clientCache = JSON.parse(ct); } catch (err) { root.clientCache = []; }
        root.computeBusy();
    }

    function dockSmartOn(name) {
        if (!root.dockEnabled || (root.monitor !== "" && name !== root.monitor)) return false;
        var cfg = root.dockCfgFor(name);
        return (cfg.hideMode !== undefined ? cfg.hideMode : root.hideMode) === "smart";
    }

    function dockZoneFor(name) {
        var cfg = root.dockCfgFor(name);
        var icon = cfg.iconSize !== undefined ? cfg.iconSize : root.iconSize;
        return icon + root.topPad + root.bottomPad + (cfg.margin !== undefined ? cfg.margin : root.margin);
    }

    function computeBusy() {
        var res = DockSmartHide.busyMonitors(monData, root.clientCache, { smart: root.dockSmartOn, zoneFor: root.dockZoneFor });
        if (JSON.stringify(res) !== JSON.stringify(busyMonitors)) busyMonitors = res;
    }

    // Events that cannot change Dock items; anything else may move, minimize or reveal windows.
    readonly property var quietEvents: ["windowtitle", "windowtitlev2", "activewindow", "activewindowv2", "activelayout",
        "screencast", "screencastv2", "urgent", "bell", "submap", "custom"]
    property bool eventRebuild: false
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            // hyprlerp announces snaps, zoom, maximize and un-snaps; no Dock items change.
            if (event.name === "windowplacement") {
                if (DockSmartHide.applyPlacementEvent(root.clientCache, event.data)) root.computeBusy();
                return;
            }
            if (root.quietEvents.indexOf(event.name) < 0) root.eventRebuild = true;
            busyDebounce.restart(); tickDebounce.restart();
        }
    }
    // One rebuild per burst: a workspace switch fires several events, and each rebuild may move tiles.
    Timer {
        id: busyDebounce; interval: 120; repeat: false
        onTriggered: {
            var tick = root.rebuildTick;
            root.refreshBusy();
            if (root.eventRebuild && root.rebuildTick === tick) root.rebuild();
            root.eventRebuild = false;
        }
    }

    Component.onCompleted: { Quickshell.execDetached(["mkdir", "-p", configDir]); rebuild(); refreshBusy(); trashCheck(); }

    FileView {
        id: store
        path: root.configDir + "/pinned.json"
        printErrors: false
        onSaveFailed: {
            root.writingPins = false; pinWriteTimer.stop();
            if (root.pinReloadPending) { root.pinReloadPending = false; pinReloadSoon.restart(); }
        }
        onLoaded: {
            var a;
            try { a = JSON.parse(text()); } catch (err) { return; }
            if (!Array.isArray(a)) return;
            var d = root.canonicalPins(a);
            if (root.writingPins) {
                if (JSON.stringify(d) !== JSON.stringify(root.pinned)) root.pinReloadPending = true;
                return;
            }
            var changed = JSON.stringify(d) !== JSON.stringify(root.pinned);
            var dirty = JSON.stringify(d) !== JSON.stringify(a);
            if (!changed && !dirty) return;
            root.pinned = d;
            if (dirty) root.persistPins(d); else root.rebuild();
        }
    }

    IpcHandler {
        target: "dock"

        function pins(): string { return JSON.stringify(root.pinned); }

        function pinDetails(): string {
            var out = [];
            for (var i = 0; i < root.items.length; i++) {
                var item = root.items[i];
                if (item.kind === "app" && item.pinned && !item.special)
                    out.push({ kind: "app", key: item.key, name: item.name, icon: item.icon, pinned: true, special: false });
            }
            return JSON.stringify(out);
        }

        function pinfolder(p: string): void { root.pinFolder(p); }
        function unpinfolder(p: string): void { root.unpinFolder(p); }
        function stack(p: string): void { root.stackRequest(p); }
        function fan(p: string): void { root.stackRequest(p); }
        // View content as for a pinned folder: auto | fan | grid | list.
        function stackView(p: string, v: string): void { root.setStackViewAs(root.expandPath(p), v); }

        function pin(id: string): void {
            var e = root.pinEntry(id);
            if (!e) return;
            var key = root.pinKey(e.id), out = root.pinned.slice(), have = false;
            for (var i = 0; i < root.pinned.length; i++) if (root.pinKey(root.pinned[i]) === key) { have = true; break; }
            if (!have) out.push(e.id);
            root.persistPins(out);
        }

        function unpin(id: string): void {
            var key = root.pinKey(id), out = [];
            for (var i = 0; i < root.pinned.length; i++) if (root.pinKey(root.pinned[i]) !== key) out.push(root.pinned[i]);
            root.persistPins(out);
        }

        function reset(): void { root.resetPins(); }
    }

    Connections { target: ToplevelManager.toplevels; function onValuesChanged() { root.rebuild(); settle.restart(); tickDebounce.restart(); } }
    Connections { target: DesktopEntries.applications; function onValuesChanged() { root.rebuild(); } }
    Connections { target: Quickshell; function onScreensChanged() { root.refreshBusy(); root.rebuild(); } }

    Timer { id: settle; interval: 350; repeat: false; onTriggered: { root.rebuild(); root.refreshBusy(); } }
    Timer { id: pruneTimer; interval: 8200; repeat: false; onTriggered: root.rebuild() }

    Variants {
        model: (root.settingsReady && root.dockEnabled) ? Quickshell.screens : []
        DockWindow {
            required property var modelData
            host: root
            screenInfo: modelData
        }
    }
}
