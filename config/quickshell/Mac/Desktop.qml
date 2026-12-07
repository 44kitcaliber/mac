import QtQuick
import UI
import LerpFiles
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import LerpCore
import "components"
import "components/desktop"

Scope {
    id: root
    property var hub: null
    readonly property var dock: hub ? hub.dock : null
    readonly property var bar: hub ? hub.bar : null
    readonly property string fam: dock ? dock.fontFamily : "Open Runde"
    readonly property color accent: dock ? dock.accent : "#0A84FF"
    readonly property bool darkMode: dock ? dock.darkMode : true
    readonly property int iconSize: dock ? Math.max(32, Math.min(128, Math.round(dock.desktopIconSize || 64))) : 64
    readonly property string home: Quickshell.env("HOME")
    readonly property string dir: XdgDirs.desktopDir

    function cloneObj(src) {
        var out = {};
        for (var k in src) out[k] = src[k];
        return out;
    }
    function itemDisplayName(it) {
        return it ? (it.isApp ? it.name.replace(/\.desktop$/i, "") : it.name) : "";
    }
    function dirCountText(f) {
        var n = Number(f.extra);
        return n + " " + (n === 1 ? I18n.tr("item") : I18n.tr("items"));
    }
    function dirPaths(sel) {
        return sel.filter(function (s) { return s.isDir; }).map(function (s) { return s.path; });
    }

    DesktopFiles { id: desktopFiles; path: root.dir }

    // Shared thumbnail worker keeps full-res image decoding off the QML thread.
    property var thumbs: ({})
    property int thumbRevision: 0
    property int thumbRequest: -1
    function requestThumbs(list) {
        var paths = [];
        for (var i = 0; i < list.length; i++)
            if (list[i] && list[i].kind === "Image" && !root.thumbs[list[i].path]) paths.push(list[i].path);
        if (paths.length === 0) return;
        Thumbnails.cancel(root.thumbRequest);
        root.thumbRequest = Thumbnails.request(paths);
    }
    Connections {
        target: Thumbnails
        function onThumbnailReady(src, thumb) {
            var t = root.thumbs;
            t[src] = Paths.fileUrl(thumb);
            root.thumbs = t;
            root.thumbRevision++;
        }
    }

    readonly property bool enabled: dock ? dock.desktopIcons : true
    function screenSettings(name) { return DesktopLayout.screenMetrics(dock, name); }
    readonly property var enabledScreens: Quickshell.screens.filter(function (s) {
        return root.screenSettings(s.name).enabled;
    })

    readonly property var items: desktopFiles.entries
    property var places: ({})

    property var selection: ({})
    readonly property int selectionCount: Object.keys(selection).length
    function isSelected(path) { return selection[path] === true; }
    function selectOnly(path) { var m = {}; m[path] = true; selection = m; }
    function selectAll() {
        var m = {};
        for (var i = 0; i < items.length; i++) m[items[i].path] = true;
        selection = m;
    }
    function clearSelection() { if (selectionCount > 0) selection = ({}); }
    function toggleSelect(path) {
        var m = cloneObj(selection);
        if (m[path]) delete m[path]; else m[path] = true;
        selection = m;
    }
    function selectedItems() {
        var out = [];
        for (var i = 0; i < items.length; i++) if (selection[items[i].path] === true) out.push(items[i]);
        return out;
    }
    onItemsChanged: {
        requestThumbs(items);
        if (selectionCount === 0) return;
        var alive = {}, m = {}, changed = false;
        for (var i = 0; i < items.length; i++) alive[items[i].path] = true;
        for (var k in selection) { if (alive[k]) m[k] = true; else changed = true; }
        if (changed) selection = m;
    }

    readonly property int cellW: Math.max(108, iconSize + 48)
    readonly property int cellH: iconSize + 52
    readonly property int gridTop: DesktopLayout.gridTop
    readonly property int gridBottom: DesktopLayout.gridBottom
    readonly property int gridSide: DesktopLayout.gridSide

    function layoutContext() {
        return { dock: dock, bar: bar, screens: Quickshell.screens };
    }
    function positionKey(screenName, name) { return DesktopLayout.positionKey(screenName, name); }
    function rectanglesOverlap(x, y, width, height, r, gap) {
        return DesktopLayout.rectanglesOverlap(x, y, width, height, r, gap);
    }
    function dockRect(screenName, screenW, screenH) {
        return DesktopLayout.dockRect(layoutContext(), screenName, screenW, screenH);
    }
    function barBottom() { return DesktopLayout.barBottom(layoutContext()); }
    function freeBottom(screenName, screenW, screenH, x0, x1) {
        return DesktopLayout.freeBottom(layoutContext(), screenName, screenW, screenH, x0, x1);
    }
    function blockers(screenName, screenW, screenH) {
        return DesktopLayout.blockers(layoutContext(), screenName, screenW, screenH);
    }
    function placeNear(w, h, px, py, screenName, screenW, screenH) {
        return DesktopLayout.placeNear(w, h, px, py, layoutContext(), screenName, screenW, screenH);
    }
    function collidesWithDock(x, y, screenName, screenW, screenH) {
        return DesktopLayout.collidesWithDock(layoutContext(), x, y, screenName, screenW, screenH);
    }
    function gridCells(screenW, screenH, screenName) {
        return DesktopLayout.gridCells(screenW, screenH, screenSettings(screenName));
    }
    function isCellFree(cell, screenName, screenW, screenH, occupied) {
        return DesktopLayout.isCellFree(layoutContext(), screenSettings(screenName), cell, screenName, screenW, screenH, occupied);
    }
    function computeLayout(screenName, screenW, screenH) {
        return DesktopLayout.computeLayout(layoutContext(), items, places, screenName, screenW, screenH);
    }
    function nearestFreePlace(name, screenName, x, y, screenW, screenH, layout) {
        return DesktopLayout.nearestFreePlace(layoutContext(), name, screenName, x, y, screenW, screenH, layout);
    }

    property var folderColors: ({})
    // [backTop, backBottom, frontTop, frontBottom, badgeTint]
    readonly property var folderPalette: ({
        blue:   ["#63C2F7", "#3CA4EA", "#58BCF4", "#3296E0", "#165C92"],
        red:    ["#FF7A73", "#EE4B42", "#FF6860", "#DE3830", "#7E1712"],
        orange: ["#FFBA5A", "#F78A1E", "#FFAC3E", "#E6740D", "#7D3B04"],
        yellow: ["#FFE266", "#F2BE18", "#FFD942", "#E2AB08", "#7A5902"],
        green:  ["#6EE482", "#34C254", "#59DC72", "#24AD43", "#115C22"],
        purple: ["#CF85F7", "#A350E0", "#C572F4", "#8F3DD1", "#4C1978"],
        gray:   ["#B8BDC4", "#8B919A", "#AEB3BA", "#787E87", "#3D4148"],
        pink:   ["#FF85B0", "#EF4782", "#FF6D9E", "#DF316E", "#7E143B"],
        teal:   ["#72DFEE", "#2EB7CE", "#5AD5E7", "#1EA2BA", "#0F5564"],
        indigo: ["#9290F7", "#5C5AE0", "#807EF4", "#4A48CC", "#252473"],
        mint:   ["#8CF0CF", "#43CEA4", "#74E9C2", "#2FB88E", "#135F48"],
        cyan:   ["#8CE0FF", "#38B6F0", "#74D7FF", "#23A1DF", "#10557A"],
        brown:  ["#CCA882", "#9E7852", "#BF9A72", "#8A6542", "#4C341E"]
    })
    readonly property var folderSwatches: [
        { name: "red",    label: "Red",    color: "#FF453A" },
        { name: "orange", label: "Orange", color: "#FF9F0A" },
        { name: "yellow", label: "Yellow", color: "#FFD60A" },
        { name: "green",  label: "Green",  color: "#30D158" },
        { name: "blue",   label: "Blue",   color: "#0A84FF" },
        { name: "purple", label: "Purple", color: "#BF5AF2" },
        { name: "gray",   label: "Gray",   color: "#8E8E93" }
    ]
    readonly property var extraFolderSwatches: [
        { name: "pink",   label: "Pink",   color: "#FF375F" },
        { name: "teal",   label: "Teal",   color: "#40C8E0" },
        { name: "indigo", label: "Indigo", color: "#5E5CE6" },
        { name: "mint",   label: "Mint",   color: "#63E6BE" },
        { name: "cyan",   label: "Cyan",   color: "#64D2FF" },
        { name: "brown",  label: "Brown",  color: "#AC8E68" }
    ]
    function folderSwatchByName(name) {
        if (!name || name === "none") return null;
        var all = folderSwatches.concat(extraFolderSwatches);
        for (var i = 0; i < all.length; i++) if (all[i].name === name) return all[i];
        return null;
    }
    function folderTagColor(path) {
        var sw = folderSwatchByName(folderColors[path]);
        return sw ? sw.color : "";
    }
    function folderBadgeKind(path) {
        var g = folderGlyphs[path] || "";
        return g.indexOf("sym:") === 0 ? g.substring(4) : "";
    }
    function folderBadgeEmoji(path) {
        var g = folderGlyphs[path] || "";
        return g.indexOf("emoji:") === 0 ? g.substring(6) : "";
    }
    function folderBadgeColor(path) {
        var p = folderPalette[folderColors[path] || "blue"] || folderPalette.blue;
        return p[4] || Qt.rgba(0, 0, 0, 0.34);
    }
    function folderPackColor(c) {
        if (!c || c === "none" || c === "blue") return "default";
        return c === "gray" ? "grey" : c;
    }

    readonly property string cacheHome: Quickshell.env("XDG_CACHE_HOME") || (home + "/.cache")
    readonly property string folderDir: cacheHome + "/lerp/desktop-folders"
    property bool folderIconsReady: false
    function folderSvg(c) {
        return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128"><defs>'
            + '<linearGradient id="back" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="' + c[0] + '"/><stop offset="1" stop-color="' + c[1] + '"/></linearGradient>'
            + '<linearGradient id="front" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="' + c[2] + '"/><stop offset="1" stop-color="' + c[3] + '"/></linearGradient></defs>'
            + '<path d="M10 34c0-5.5 4.5-10 10-10h26c3.2 0 6.2 1.5 8.1 4l4.8 6H108c5.5 0 10 4.5 10 10v14H10z" fill="url(#back)"/>'
            + '<rect x="16" y="38" width="96" height="14" rx="5" fill="#ffffff" opacity="0.88"/>'
            + '<path d="M10 46c0-4.4 3.6-8 8-8h92c4.4 0 8 3.6 8 8v54c0 5.5-4.5 10-10 10H20c-5.5 0-10-4.5-10-10z" fill="url(#front)"/>'
            + '<path d="M18 38h92c4.4 0 8 3.6 8 8v3H10v-3c0-4.4 3.6-8 8-8z" fill="#ffffff" opacity="0.22"/>'
            + '<path d="M10 99v1c0 5.5 4.5 10 10 10h88c5.5 0 10-4.5 10-10v-1c0 5-4.5 9-10 9H20c-5.5 0-10-4-10-9z" fill="#000000" opacity="0.16"/></svg>';
    }
    function folderGenCommand() {
        var cmd = ["sh", "-c", "d=\"$1\"; shift; mkdir -p \"$d\"; while [ $# -ge 2 ]; do printf '%s' \"$2\" > \"$d/$1.svg\"; shift 2; done", "sh", folderDir];
        for (var n in folderPalette) { cmd.push(n); cmd.push(folderSvg(folderPalette[n])); }
        return cmd;
    }
    Process {
        running: true
        command: root.folderGenCommand()
        onExited: root.folderIconsReady = true
    }
    FileView {
        id: colorFile
        path: Paths.config("lerp/desktop-colors.json")
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { root.folderColors = JSON.parse(text()); } catch (e) { root.folderColors = ({}); } }
    }

    // Stored as "sym:<kind>", "emoji:<char>", or an icon-pack glyph name.
    property var folderGlyphs: ({})
    readonly property var symbolSections: [
        { title: "Essentials", items: ["star", "heart", "home", "user", "folder", "doc", "inbox", "calendar", "clock", "lock", "key", "gear"] },
        { title: "Creative & Tech", items: ["code", "terminal", "globe", "briefcase", "camera", "video", "music", "headphones", "gamepad", "book", "sparkle", "bolt"] },
        { title: "Animals & Nature", items: ["sun", "sunrise", "moon", "cloud", "flame", "leaf", "droplet", "snowflake", "compass", "paw", "rocket", "plane"] },
        { title: "More", items: ["trophy", "gift", "tag", "eye", "archive", "link"] }
    ]
    readonly property var emojiSections: [
        { title: "Smileys & Symbols", items: ["\uD83E\uDD13", "\uD83D\uDE0E", "\uD83D\uDE00", "\uD83E\uDD73", "\uD83E\uDD29", "\uD83D\uDD25", "\uD83D\uDCA1", "\u2728", "\u2764\uFE0F", "\u2B50", "\uD83C\uDFAF", "\u26A1"] },
        { title: "Work & Tech", items: ["\uD83D\uDCBB", "\uD83D\uDCF1", "\uD83D\uDCC1", "\uD83D\uDCDD", "\uD83D\uDCDA", "\uD83C\uDFA8", "\uD83C\uDFB5", "\uD83C\uDFAE", "\uD83D\uDCF7", "\uD83C\uDFAC", "\uD83D\uDD12", "\uD83D\uDD11"] },
        { title: "Animals & Nature", items: ["\uD83C\uDF0D", "\u2600\uFE0F", "\uD83C\uDF19", "\uD83C\uDF08", "\uD83C\uDF3F", "\uD83C\uDF38", "\uD83C\uDF0A", "\u2744\uFE0F", "\uD83D\uDE80", "\u2708\uFE0F", "\uD83C\uDFE0", "\uD83D\uDC3E"] },
        { title: "Objects", items: ["\uD83C\uDF81", "\uD83C\uDFC6", "\uD83D\uDC8E", "\u2615", "\uD83C\uDF55", "\uD83C\uDFA7", "\uD83D\uDEE0\uFE0F", "\uD83D\uDCE6", "\uD83D\uDCBC", "\uD83E\uDDEA", "\uD83E\uDDED", "\uD83D\uDCCC"] }
    ]
    FileView {
        id: glyphFile
        path: Paths.config("lerp/desktop-glyphs.json")
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { root.folderGlyphs = JSON.parse(text()); } catch (e) { root.folderGlyphs = ({}); } }
    }
    function setFolderGlyph(paths, name) {
        var m = cloneObj(folderGlyphs);
        for (var i = 0; i < paths.length; i++) { if (name === "") delete m[paths[i]]; else m[paths[i]] = name; }
        folderGlyphs = m;
        AtomicFile.write(Paths.config("lerp/desktop-glyphs.json"), JSON.stringify(m));
    }
    function glyphIcon(color, glyph) {
        if (!glyph || glyph.indexOf("sym:") === 0 || glyph.indexOf("emoji:") === 0) return "";
        return Icons.cached("folder_color_" + folderPackColor(color) + "_" + glyph, iconSize);
    }
    function folderBaseIcon(color, px) {
        var sz = px || iconSize;
        if (color && folderPalette[color] !== undefined) {
            var pk = Icons.cached("folder_color_" + folderPackColor(color), sz);
            if (pk !== "") return pk;
            if (folderIconsReady) return Paths.fileUrl(folderDir + "/" + color + ".svg");
        }
        return dock && dock.iconSrc ? dock.iconSrc("folder", sz) : Icons.src("folder", sz);
    }
    function setFolderColor(paths, name) {
        var m = cloneObj(folderColors);
        for (var i = 0; i < paths.length; i++) { if (name === "none" || name === "") delete m[paths[i]]; else m[paths[i]] = name; }
        folderColors = m;
        AtomicFile.write(Paths.config("lerp/desktop-colors.json"), JSON.stringify(m));
    }

    property var info: ({})
    function loadInfo(it) {
        info = ({});
        statProc.running = false;
        statProc.command = ["sh", "-c",
            "stat -L --printf '%s\\t%W\\t%Y\\t%A\\t%U\\n' -- \"$1\" 2>/dev/null || stat --printf '%s\\t%W\\t%Y\\t%A\\t%U\\n' -- \"$1\"; "
            + "if [ -d \"$1\" ]; then ls -A -- \"$1\" 2>/dev/null | wc -l; else { file -b --mime-type -- \"$1\" 2>/dev/null || echo; }; fi; "
            + "if [ -L \"$1\" ]; then readlink -f -- \"$1\"; fi; true", "sh", it.path];
        statProc.running = true;
    }
    Process {
        id: statProc
        stdout: StdioCollector {
            onStreamFinished: {
                var l = text.split("\n"), a = (l[0] || "").split("\t");
                root.info = { size: Number(a[0]), birth: Number(a[1]), mod: Number(a[2]), perms: a[3] || "", owner: a[4] || "",
                              extra: (l[1] || "").trim(), link: (l[2] || "").trim(), ready: true };
            }
        }
    }
    function humanSize(n) {
        if (isNaN(n)) return "\u2014";
        var u = ["bytes", "KB", "MB", "GB", "TB"], i = 0, v = n;
        while (v >= 1000 && i < u.length - 1) { v /= 1000; i++; }
        return (i === 0 ? String(n) : (v >= 100 ? v.toFixed(0) : v.toFixed(1))) + " " + u[i];
    }
    function fmtDate(sec) {
        if (!sec || sec <= 0 || isNaN(sec)) return "\u2014";
        return Qt.formatDateTime(new Date(sec * 1000), "ddd d MMM yyyy, HH:mm");
    }
    function kindOf(it, f) {
        if (it.isApp) return I18n.tr("Application");
        if (it.isDir) return it.isLink ? I18n.tr("Folder link") : I18n.tr("Folder");
        var m = f && f.extra ? f.extra : "";
        var e = it.name.indexOf(".") > 0 ? it.name.split(".").pop().toUpperCase() : "";
        if (it.kind === "Image") return I18n.tr("Image") + (e ? " (" + e + ")" : "");
        if (m.indexOf("text/") === 0) return I18n.tr("Text document") + (e ? " (" + e + ")" : "");
        if (m.indexOf("video/") === 0) return I18n.tr("Video") + (e ? " (" + e + ")" : "");
        if (m.indexOf("audio/") === 0) return I18n.tr("Audio") + (e ? " (" + e + ")" : "");
        if (m === "application/pdf") return "PDF " + I18n.tr("document");
        return e ? e + " " + I18n.tr("file") : I18n.tr("Document");
    }

    signal linkFinished(int code)
    signal pathPicked(string path)
    readonly property bool picking: folderPicker.running
    function linkFolder(path) {
        linkProc.running = false;
        linkProc.command = ["sh", "-c",
            "p=\"$1\"; d=\"$2\"; case \"$p\" in '~') p=\"$HOME\";; '~/'*) p=\"$HOME/${p#'~/'}\";; esac; "
            + "[ \"$p\" != / ] && p=\"${p%/}\"; [ -e \"$p\" ] || exit 1; mkdir -p \"$d\"; "
            + "n=$(basename \"$p\"); [ \"$p\" = / ] && n=root; t=\"$d/$n\"; i=2; "
            + "while [ -e \"$t\" ] || [ -L \"$t\" ]; do t=\"$d/$n $i\"; i=$((i+1)); done; ln -s -- \"$p\" \"$t\"", "sh", path, root.dir];
        linkProc.running = true;
    }
    Process {
        id: linkProc
        onExited: code => { root.linkFinished(code); if (code === 0) desktopFiles.refresh(); }
    }
    FolderPicker {
        id: folderPicker
        onPicked: p => root.pathPicked(p)
    }
    function pickFolder() { folderPicker.pick(); }

    function iconSourceFor(m) {
        if (m.kind === "Image") { root.thumbRevision; return root.thumbs[m.path] || ""; }
        if (m.isDir) {
            var c = folderColors[m.path];
            var gi = glyphIcon(c, folderGlyphs[m.path]);
            if (gi !== "") return gi;
            return folderBaseIcon(c, iconSize);
        }
        if (m.isApp) return appIcon(m.path);
        return Icons.src("text-x-generic", iconSize);
    }

    function scan() { desktopFiles.refresh(); }

    FileView {
        id: placeFile
        path: Paths.config("lerp/desktop.json")
        watchChanges: true
        printErrors: false
        property bool writingPlaces: false
        property bool reloadPending: false
        onFileChanged: {
            if (writingPlaces) { reloadPending = true; return; }
            reload();
        }
        onLoaded: { try { root.places = JSON.parse(text()); } catch (e) { root.places = ({}); } }
    }
    Timer {
        id: placeWriteGuard
        interval: 600
        onTriggered: {
            placeFile.writingPlaces = false;
            if (placeFile.reloadPending) { placeFile.reloadPending = false; placeFile.reload(); }
        }
    }

    function savePlaces() {
        placeFile.writingPlaces = true;
        placeFile.setText(JSON.stringify(places, null, 2));
        placeWriteGuard.restart();
    }
    function setPlace(name, screenName, x, y) {
        var m = cloneObj(places);
        m[positionKey(screenName, name)] = { x: x, y: y };
        places = m; savePlaces();
    }
    function setPlaces(screenName, byName) {
        var m = cloneObj(places);
        for (var n in byName) m[positionKey(screenName, n)] = byName[n];
        places = m; savePlaces();
    }

    function openItem(it) {
        if (it.isApp) {
            var id = it.name.replace(/\.desktop$/i, "");
            var launchScript = "if command -v dex >/dev/null 2>&1; then dex \"$1\" && exit 0; fi; "
                + "if command -v gtk-launch >/dev/null 2>&1; then gtk-launch \"$2\" 2>/dev/null && exit 0; fi; "
                + "exec_line=$(awk -F= '$0 == \"[Desktop Entry]\" { active=1; next } active && /^\\[/ { exit } active && $1 == \"Exec\" { sub(/^[^=]*=/, \"\"); print; exit }' \"$1\"); "
                + "terminal=$(awk -F= '$0 == \"[Desktop Entry]\" { active=1; next } active && /^\\[/ { exit } active && $1 == \"Terminal\" { print tolower($2); exit }' \"$1\"); "
                + "exec_line=$(printf '%s\\n' \"$exec_line\" | sed -E 's/%[fFuUdDnNickvm]//g; s/%%/%/g'); "
                + "[ -n \"$exec_line\" ] || exec xdg-open \"$1\"; "
                + "if [ \"$terminal\" = true ]; then for t in x-terminal-emulator kitty foot alacritty wezterm konsole xfce4-terminal xterm; do c=$(command -v \"$t\" 2>/dev/null) || continue; \"$c\" -e sh -c \"$exec_line\" && exit 0; done; fi; "
                + "exec sh -c \"$exec_line\"";
            Quickshell.execDetached(["sh", "-c", launchScript, "sh", it.path, id]);
            return;
        }
        if (it.isDir) AppHelpers.openInFileManager(it.path);
        else DesktopToolsService.openPath(it.path);
    }
    function newFolder() { desktopFiles.newFolder(); }
    function combine(aPath, bPath) { desktopFiles.combine(aPath, bPath); }
    function moveInto(srcPath, folderPath) { moveMany([srcPath], folderPath); }
    function moveMany(paths, folderPath) { desktopFiles.moveInto(paths, folderPath); }
    function copyMany(paths, folderPath) { desktopFiles.copyInto(paths, folderPath); }
    function urlToPath(u) {
        var s = String(u || "");
        if (s.indexOf("file://") !== 0) return "";
        s = s.substring(7);
        try { s = decodeURIComponent(s); } catch (e) {}
        return s.length > 1 ? s.replace(/\/+$/, "") : s;
    }
    property string dragSourceScreen: ""
    property real dragStartX: 0
    property real dragStartY: 0
    function trash(path) { trashMany([path]); }
    function trashMany(paths) {
        Trash.trash(paths);
        clearSelection();
        desktopFiles.refresh();
    }

    Process {
        id: fileOpProc
        onExited: desktopFiles.refresh()
    }
    function runFileOp(script, extraArgs) {
        fileOpProc.running = false;
        fileOpProc.command = ["sh", "-c", script, "sh", root.dir].concat(extraArgs);
        fileOpProc.running = true;
    }
    function compressItems(sel) {
        if (!sel || sel.length === 0) return;
        var base = sel.length === 1 ? sel[0].name : "Archive";
        var names = sel.map(function (it) { return it.name; });
        var script = "d=\"$1\"; base=\"$2\"; shift 2; cd -- \"$d\" || exit 1; "
            + "if command -v zip >/dev/null 2>&1; then "
            + "  out=\"$base.zip\"; i=2; while [ -e \"$out\" ]; do out=\"$base $i.zip\"; i=$((i+1)); done; "
            + "  zip -qr -- \"$out\" \"$@\"; "
            + "else "
            + "  out=\"$base.tar.gz\"; i=2; while [ -e \"$out\" ]; do out=\"$base $i.tar.gz\"; i=$((i+1)); done; "
            + "  tar -czf \"$out\" -- \"$@\"; "
            + "fi";
        runFileOp(script, [base].concat(names));
    }
    function duplicateItems(sel) {
        if (!sel || sel.length === 0) return;
        var names = sel.map(function (it) { return it.name; });
        var script = "d=\"$1\"; shift; cd -- \"$d\" || exit 1; "
            + "for n in \"$@\"; do "
            + "  if [ -d \"$n\" ] || [ \"${n#*.}\" = \"$n\" ] || [ \"${n#.}\" != \"$n\" ]; then stem=\"$n\"; ext=\"\"; "
            + "  else stem=\"${n%.*}\"; ext=\".${n##*.}\"; fi; "
            + "  t=\"$stem copy$ext\"; i=2; while [ -e \"$t\" ] || [ -L \"$t\" ]; do t=\"$stem copy $i$ext\"; i=$((i+1)); done; "
            + "  cp -a -- \"$n\" \"$t\"; "
            + "done";
        runFileOp(script, names);
    }
    function makeAliases(sel) {
        if (!sel || sel.length === 0) return;
        var names = sel.map(function (it) { return it.name; });
        var script = "d=\"$1\"; shift; cd -- \"$d\" || exit 1; "
            + "for n in \"$@\"; do "
            + "  t=\"$n alias\"; i=2; while [ -e \"$t\" ] || [ -L \"$t\" ]; do t=\"$n alias $i\"; i=$((i+1)); done; "
            + "  ln -s -- \"$d/$n\" \"$t\"; "
            + "done";
        runFileOp(script, names);
    }
    function copyItems(sel) {
        if (!sel || sel.length === 0) return;
        var paths = sel.map(function (it) { return it.path; }).join("\n");
        Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | wl-copy", "sh", paths]);
    }
    function shareItems(sel) {
        if (!sel || sel.length === 0) return;
        copyItems(sel);
        var label = sel.length === 1 ? sel[0].name : (sel.length + " " + I18n.tr("items"));
        NotificationService.post(I18n.tr("Share"), I18n.tr("Copied") + " \"" + label + "\" " + I18n.tr("to clipboard."));
    }

    // Keep desktop layers mapped across workspace switches; fade per screen on fullscreen transitions only.
    readonly property var fullscreenNow: root.bar ? root.bar.screenFullscreen : ({})
    readonly property var hiddenScreens: {
        var now = root.fullscreenNow || ({}), out = {};
        for (var name in now) if (now[name] === true) out[name] = true;
        return out;
    }
    function revealFor(screenName) { return root.hiddenScreens[screenName] === true ? 0 : 1; }

    Variants {
        model: root.enabledScreens
        Scope {
            id: screenScope
            required property var modelData
            PanelWindow {
                id: w
                readonly property var modelData: screenScope.modelData
                screen: screenScope.modelData
                readonly property var metrics: root.screenSettings(modelData.name)
                readonly property int iconSize: metrics.iconSize
                readonly property int cellW: metrics.cellW
                readonly property int cellH: metrics.cellH
                readonly property bool primaryScreen: Quickshell.screens.length > 0 && modelData.name === Quickshell.screens[0].name
                property var layoutMap: {
                    var _items = root.items.length, _places = root.places;
                    return root.computeLayout(modelData.name, width, height);
                }
                anchors { top: true; bottom: true; left: true; right: true }
                exclusionMode: ExclusionMode.Ignore
                color: "transparent"
                WlrLayershell.namespace: "lerp-desktop"
                WlrLayershell.layer: WlrLayer.Bottom
                WlrLayershell.keyboardFocus: ((inlineRename.open || linkSheet.open) && !root.picking) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand

                readonly property bool sheetOpen: inlineRename.open || previewSheet.open || picSheet.open || linkSheet.open || glyphSheet.open
                function closeSheets() { inlineRename.cancel(); previewSheet.open = false; picSheet.open = false; linkSheet.open = false; glyphSheet.open = false; }

                Connections {
                    target: Hyprland
                    function onRawEvent(ev) {
                        if (!ev) return;
                        var n = ev.name;
                        var wsSwitch = (n === "workspace" || n === "workspacev2" || n === "activespecial");
                        var winFocus = (n === "openwindow") || (n === "activewindow" && ev.data && ev.data !== ",");
                        if (!wsSwitch && !winFocus) return;
                        if (dctx.open) dctx.item = undefined;
                        if (inlineRename.open) inlineRename.cancel();
                        if (wsSwitch && w.sheetOpen) w.closeSheets();
                    }
                }

                function placeSheet(sh) {
                    var top = root.barBottom() + 8;
                    var bottom = root.freeBottom(modelData.name, width, height, (width - sh.width) / 2, (width + sh.width) / 2) - 8;
                    var p = root.placeNear(sh.width, sh.height, (width - sh.width) / 2, top + Math.max(0, (bottom - top - sh.height) / 2) - 16, modelData.name, width, height);
                    sh.x = p.x; sh.y = p.y;
                }
                function placeCustomize(sh, paths) {
                    var name = "";
                    if (paths && paths.length > 0) {
                        for (var i = 0; i < root.items.length; i++) {
                            if (root.items[i].path === paths[0]) { name = root.items[i].name; break; }
                        }
                    }
                    var anchor = name !== "" ? layoutMap[name] : null;
                    if (!anchor) { placeSheet(sh); return; }
                    var W = width, H = height, n = modelData.name;
                    var gap = Math.round(12 * (root.dock ? root.dock.labelK : 1));
                    var leftOpt = root.placeNear(sh.width, sh.height, anchor.x - sh.width - gap, anchor.y - 4, n, W, H);
                    var rightOpt = root.placeNear(sh.width, sh.height, anchor.x + w.cellW + gap, anchor.y - 4, n, W, H);
                    var chosen = (anchor.x - sh.width - gap >= 8 && leftOpt.score <= rightOpt.score) ? leftOpt : rightOpt;
                    sh.x = chosen.x; sh.y = chosen.y;
                }

                property bool dragActive: false
                property real dragDX: 0
                property real dragDY: 0
                property string dropPath: ""
                property bool marqueeActive: false
                property real mqX0: 0
                property real mqY0: 0
                property real mqX1: 0
                property real mqY1: 0

                function iconAt(x, y) {
                    for (var i = 0; i < root.items.length; i++) {
                        var p = layoutMap[root.items[i].name];
                        if (p && x >= p.x + 4 && x <= p.x + w.cellW - 4 && y >= p.y + 2 && y <= p.y + w.cellH - 2) return root.items[i];
                    }
                    return null;
                }
                function itemsInRect(x0, y0, x1, y1) {
                    var l = Math.min(x0, x1), r = Math.max(x0, x1), t = Math.min(y0, y1), b = Math.max(y0, y1), out = [];
                    for (var i = 0; i < root.items.length; i++) {
                        var p = layoutMap[root.items[i].name];
                        if (!p) continue;
                        var bx = p.x + (w.cellW - (w.iconSize + 16)) / 2, bw = w.iconSize + 16;
                        if (bx < r && bx + bw > l && p.y < b && p.y + w.cellH - 8 > t) out.push(root.items[i]);
                    }
                    return out;
                }

                // Separate keyboard cursor avoids disrupting sheet focus order.
                property bool gridKeys: false
                property int iconFocus: -1
                function focusIcon(i) {
                    if (i < 0 || i >= root.items.length) return;
                    var d = iconRepeater.itemAt(i);
                    if (!d || !d.item) return;
                    iconFocus = i;
                    root.selectOnly(d.item.path);
                    d.forceActiveFocus();
                }
                // Clear delegate focus explicitly so Return cannot reactivate after Escape.
                function clearIconFocus() {
                    if (iconFocus >= 0) {
                        var d = iconRepeater.itemAt(iconFocus);
                        if (d) d.focus = false;
                    }
                    iconFocus = -1;
                    gridKeys = false;
                }
                function stepIcon(dx, dy) {
                    var n = root.items.length;
                    if (n === 0) return;
                    if (iconFocus < 0 || iconFocus >= n) { focusIcon(0); return; }
                    var p = layoutMap[root.items[iconFocus].name];
                    if (!p) { focusIcon(0); return; }
                    var best = -1, bestScore = Infinity;
                    for (var i = 0; i < n; i++) {
                        if (i === iconFocus) continue;
                        var q = layoutMap[root.items[i].name];
                        if (!q) continue;
                        var along = dx !== 0 ? q.x - p.x : q.y - p.y;
                        if (dx > 0 ? along <= 1 : dx < 0 ? along >= -1 : false) continue;
                        if (dy > 0 ? along <= 1 : dy < 0 ? along >= -1 : false) continue;
                        var across = dx !== 0 ? Math.abs(q.y - p.y) : Math.abs(q.x - p.x);
                        var score = Math.abs(along) + across * 0.6;
                        if (score < bestScore) { bestScore = score; best = i; }
                    }
                    if (best >= 0) focusIcon(best);
                }
                function itemIndex(path) {
                    for (var i = 0; i < root.items.length; i++) if (root.items[i].path === path) return i;
                    return -1;
                }

                function finishDrag(px, py, dxOverride, dyOverride) {
                    var sameScreen = (root.dragSourceScreen === "" || root.dragSourceScreen === modelData.name);
                    var moved = sameScreen
                        ? root.selectedItems().filter(function (it) { return !!layoutMap[it.name]; })
                        : root.selectedItems();
                    var dx = dxOverride !== undefined ? dxOverride : dragDX;
                    var dy = dyOverride !== undefined ? dyOverride : dragDY;
                    dragActive = false; dragDX = 0; dragDY = 0; dropPath = "";
                    if (moved.length === 0) return;
                    var target = iconAt(px, py);
                    if (target && root.isSelected(target.path)) target = null;
                    if (target && target.isDir) { root.moveMany(moved.map(function (it) { return it.path; }), target.path); return; }
                    if (target && moved.length === 1) { root.combine(moved[0].path, target.path); return; }

                    var layout = root.cloneObj(layoutMap);
                    var start = {};
                    for (var i = 0; i < moved.length; i++) {
                        if (layout[moved[i].name]) {
                            start[moved[i].name] = layout[moved[i].name];
                            delete layout[moved[i].name];
                        }
                    }
                    var result = {}, any = false;
                    for (var j = 0; j < moved.length; j++) {
                        var n = moved[j].name, o = start[n];
                        var tx = (sameScreen && o) ? (o.x + dx) : (px - w.cellW / 2 + j * 16);
                        var ty = (sameScreen && o) ? (o.y + dy) : (py - w.cellH / 2 + j * 16);
                        var f = root.nearestFreePlace(n, modelData.name, tx, ty, width, height, layout);
                        if (f) { layout[n] = f; result[n] = { x: f.x, y: f.y }; any = true; }
                        else if (o) layout[n] = o;
                    }
                    if (any) root.setPlaces(modelData.name, result);
                }

                function handleExternalDrop(px, py, urls, move) {
                    var paths = [];
                    for (var i = 0; i < urls.length; i++) {
                        var p = root.urlToPath(urls[i]);
                        if (p !== "" && paths.indexOf(p) < 0) paths.push(p);
                    }
                    if (paths.length === 0) return false;
                    var target = iconAt(px, py);
                    if (target && target.isDir) {
                        if (move) root.moveMany(paths, target.path);
                        else root.copyMany(paths, target.path);
                        return true;
                    }
                    var layout = root.cloneObj(layoutMap);
                    var prePlaces = {}, anyPlace = false;
                    for (var j = 0; j < paths.length; j++) {
                        var base = paths[j].split("/").pop();
                        if (!base || layout[base]) continue;
                        var f = root.nearestFreePlace(base, modelData.name, px - w.cellW / 2 + j * 16, py - w.cellH / 2 + j * 16, width, height, layout);
                        if (f) { layout[base] = f; prePlaces[base] = { x: f.x, y: f.y }; anyPlace = true; }
                    }
                    if (anyPlace) root.setPlaces(modelData.name, prePlaces);
                    if (move) root.moveMany(paths, root.dir);
                    else root.copyMany(paths, root.dir);
                    return true;
                }

                Item {
                    id: iconLayer
                    anchors.fill: parent
                    opacity: root.revealFor(w.modelData.name)
                    Behavior on opacity {
                        NumberAnimation { duration: Settings.bar.reduceMotion === true ? 0 : 120; easing.type: Easing.OutCubic }
                    }
                    focus: w.gridKeys
                    Keys.onPressed: (e) => {
                        var ctrl = (e.modifiers & Qt.ControlModifier) !== 0;
                        var shift = (e.modifiers & Qt.ShiftModifier) !== 0;

                        if (e.key === Qt.Key_Escape) {
                            if (dctx.open) dctx.item = undefined;
                            else if (w.sheetOpen) w.closeSheets();
                            else { root.clearSelection(); w.clearIconFocus(); }
                            e.accepted = true;
                            return;
                        }
                        if (e.key === Qt.Key_Space && (previewSheet.open || picSheet.open)) {
                            w.closeSheets();
                            e.accepted = true;
                            return;
                        }
                        if (w.sheetOpen || dctx.open) return;

                        var sel = root.selectedItems();
                        if (e.key === Qt.Key_Left) { w.stepIcon(-1, 0); e.accepted = true; }
                        else if (e.key === Qt.Key_Right) { w.stepIcon(1, 0); e.accepted = true; }
                        else if (e.key === Qt.Key_Up) { w.stepIcon(0, -1); e.accepted = true; }
                        else if (e.key === Qt.Key_Down) { w.stepIcon(0, 1); e.accepted = true; }
                        else if (e.key === Qt.Key_Space && sel.length === 1) {
                            if (sel[0].kind === "Image") picSheet.begin(sel[0]);
                            else previewSheet.begin(sel[0]);
                            e.accepted = true;
                        }
                        else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && sel.length > 0) {
                            for (var i = 0; i < sel.length; i++) root.openItem(sel[i]);
                            w.clearIconFocus();
                            e.accepted = true;
                        }
                        else if ((e.key === Qt.Key_Delete || (ctrl && e.key === Qt.Key_Backspace)) && sel.length > 0) {
                            root.trashMany(sel.map(function (s) { return s.path; }));
                            w.clearIconFocus();
                            e.accepted = true;
                        }
                        else if (e.key === Qt.Key_F2 && sel.length === 1) {
                            inlineRename.begin(sel[0]);
                            e.accepted = true;
                        }
                        else if (ctrl && e.key === Qt.Key_A) {
                            root.selectAll();
                            e.accepted = true;
                        }
                        else if (ctrl && e.key === Qt.Key_C && sel.length > 0) {
                            root.copyItems(sel);
                            e.accepted = true;
                        }
                        else if (ctrl && e.key === Qt.Key_D && sel.length > 0) {
                            root.duplicateItems(sel);
                            e.accepted = true;
                        }
                        else if (ctrl && e.key === Qt.Key_I && sel.length === 1) {
                            previewSheet.begin(sel[0]);
                            e.accepted = true;
                        }
                        else if (ctrl && shift && e.key === Qt.Key_N) {
                            root.newFolder();
                            e.accepted = true;
                        }
                        else if ((e.key === Qt.Key_Menu || (shift && e.key === Qt.Key_F10)) && sel.length > 0) {
                            var pos = w.layoutMap[sel[0].name];
                            dctx.show(sel[0], pos ? pos.x + w.cellW / 2 : w.width / 2, pos ? pos.y + w.cellH / 2 : w.height / 2);
                            e.accepted = true;
                        }
                    }
                    Keys.onTabPressed: (e) => {
                        var n = root.items.length;
                        w.focusIcon(n === 0 ? -1 : (w.iconFocus >= 0 ? (w.iconFocus + 1) % n : 0));
                        e.accepted = true;
                    }
                    Keys.onBacktabPressed: (e) => {
                        var n = root.items.length;
                        w.focusIcon(n === 0 ? -1 : (w.iconFocus >= 0 ? (w.iconFocus - 1 + n) % n : n - 1));
                        e.accepted = true;
                    }

                    MouseArea {
                        id: ptr
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        property real px: 0
                        property real py: 0
                        property bool addMode: false
                        property var pressedItem: null
                        property string collapseTo: ""
                        property var baseSel: ({})
                        property bool moved: false

                        onPressed: mouse => {
                            px = mouse.x; py = mouse.y; moved = false; collapseTo = "";
                            addMode = (mouse.modifiers & (Qt.ControlModifier | Qt.ShiftModifier)) !== 0;
                            pressedItem = w.iconAt(mouse.x, mouse.y);
                            if (mouse.button === Qt.LeftButton) {
                                w.gridKeys = true;
                                iconLayer.forceActiveFocus();
                                w.iconFocus = pressedItem ? w.itemIndex(pressedItem.path) : -1;
                            }
                            if (mouse.button === Qt.RightButton) {
                                if (pressedItem) { if (!root.isSelected(pressedItem.path)) root.selectOnly(pressedItem.path); }
                                else root.clearSelection();
                                dctx.show(pressedItem, mouse.x, mouse.y);
                                return;
                            }
                            dctx.item = undefined;
                            if (pressedItem) {
                                if (addMode) root.toggleSelect(pressedItem.path);
                                else if (!root.isSelected(pressedItem.path)) root.selectOnly(pressedItem.path);
                                else if (root.selectionCount > 1) collapseTo = pressedItem.path;
                            } else {
                                baseSel = addMode ? root.selection : ({});
                                if (!addMode) root.clearSelection();
                            }
                        }
                        onPositionChanged: mouse => {
                            if (!pressed || !(mouse.buttons & Qt.LeftButton) || FileDrag.active) return;
                            if (!moved && Math.abs(mouse.x - px) + Math.abs(mouse.y - py) < 6) return;
                            moved = true;
                            if (pressedItem) {
                                if (!root.isSelected(pressedItem.path)) return;
                                var sel = root.selectedItems();
                                if (sel.length === 0) return;
                                var paths = sel.map(function (it) { return it.path; });
                                var iconSrc = root.iconSourceFor(pressedItem);
                                root.dragSourceScreen = w.modelData.name;
                                root.dragStartX = px;
                                root.dragStartY = py;
                                w.dragActive = true;
                                w.dragDX = 0;
                                w.dragDY = 0;
                                w.dropPath = "";
                                FileDrag.start(paths, iconSrc, w.modelData.name, w.iconSize);
                                w.dragActive = false;
                                w.dragDX = 0;
                                w.dragDY = 0;
                                w.dropPath = "";
                                root.dragSourceScreen = "";
                                pressedItem = null;
                                moved = false;
                                collapseTo = "";
                            } else {
                                w.marqueeActive = true;
                                w.mqX0 = px; w.mqY0 = py; w.mqX1 = mouse.x; w.mqY1 = mouse.y;
                                var hit = w.itemsInRect(px, py, mouse.x, mouse.y), m = root.cloneObj(baseSel);
                                for (var i = 0; i < hit.length; i++) m[hit[i].path] = true;
                                root.selection = m;
                            }
                        }
                        onReleased: mouse => {
                            if (w.dragActive) w.finishDrag(mouse.x, mouse.y);
                            else if (!moved && collapseTo !== "") root.selectOnly(collapseTo);
                            w.marqueeActive = false;
                            pressedItem = null;
                        }
                        onCanceled: { w.dragActive = false; w.dragDX = 0; w.dragDY = 0; w.dropPath = ""; w.marqueeActive = false; pressedItem = null; }
                        onDoubleClicked: mouse => {
                            if (mouse.button !== Qt.LeftButton || addMode) return;
                            var it = w.iconAt(mouse.x, mouse.y);
                            if (it) { root.openItem(it); w.clearIconFocus(); }
                        }
                    }

                    DropArea {
                        id: desktopDrop
                        anchors.fill: parent
                        enabled: !w.sheetOpen
                        function isInternal(ev) {
                            return FileDrag.active && ev && ev.formats && ev.formats.indexOf("application/x-lerp-desktop-drag") >= 0;
                        }
                        function externalMoveOnly(ev) {
                            return (ev.supportedActions & Qt.CopyAction) === 0 && (ev.supportedActions & Qt.MoveAction) !== 0;
                        }
                        function updateTarget(ev) {
                            if (isInternal(ev)) {
                                var t = w.iconAt(ev.x, ev.y);
                                w.dropPath = (t && !root.isSelected(t.path) && (t.isDir || root.selectionCount === 1)) ? t.path : "";
                                ev.accept(Qt.MoveAction);
                                return;
                            }
                            if (ev.hasUrls) {
                                var tf = w.iconAt(ev.x, ev.y);
                                w.dropPath = (tf && tf.isDir) ? tf.path : "";
                                ev.accept(externalMoveOnly(ev) ? Qt.MoveAction : Qt.CopyAction);
                                return;
                            }
                            w.dropPath = "";
                            ev.accepted = false;
                        }
                        onEntered: drag => updateTarget(drag)
                        onPositionChanged: drag => updateTarget(drag)
                        onExited: w.dropPath = ""
                        onDropped: drop => {
                            w.dropPath = "";
                            if (isInternal(drop)) {
                                drop.accept(Qt.MoveAction);
                                w.finishDrag(drop.x, drop.y, drop.x - root.dragStartX, drop.y - root.dragStartY);
                                return;
                            }
                            if (drop.hasUrls) {
                                var moveOnly = externalMoveOnly(drop);
                                if (w.handleExternalDrop(drop.x, drop.y, drop.urls, moveOnly)) {
                                    drop.accept(moveOnly ? Qt.MoveAction : Qt.CopyAction);
                                } else {
                                    drop.accepted = false;
                                }
                                return;
                            }
                            drop.accepted = false;
                        }
                    }

                    Repeater {
                        id: iconRepeater
                        model: root.items
                        delegate: DesktopIcon {
                            required property var modelData
                            readonly property var place: w.layoutMap[modelData.name] || null
                            readonly property bool moving: w.dragActive && selected
                            visible: place !== null
                            x: (place ? place.x : 0) + (moving ? w.dragDX : 0)
                            y: (place ? place.y : 0) + (moving ? w.dragDY : 0)
                            width: w.cellW; height: w.cellH
                            z: moving ? 10 : 1
                            item: modelData
                            fam: root.fam
                            accent: root.accent
                            iconSize: w.iconSize
                            selected: root.isSelected(modelData.path)
                            renaming: inlineRename.open && inlineRename.item !== null && inlineRename.item.path === modelData.path
                            dropTarget: w.dropPath === modelData.path
                            dragging: moving
                            source: root.iconSourceFor(modelData)
                            hasTag: modelData.isDir && root.folderTagColor(modelData.path) !== ""
                            tagColor: root.folderTagColor(modelData.path) || "transparent"
                            badgeKind: modelData.isDir ? root.folderBadgeKind(modelData.path) : ""
                            badgeEmoji: modelData.isDir ? root.folderBadgeEmoji(modelData.path) : ""
                            badgeColor: root.folderBadgeColor(modelData.path)
                            keyboardFocusable: true
                            onActivated: { root.openItem(modelData); w.clearIconFocus(); }
                        }
                    }

                    Repeater {
                        model: w.primaryScreen ? Plugins.desktopWidgets : []
                        delegate: PluginLoader {
                            id: desktopPlugin
                            required property var modelData
                            readonly property var cfg: (modelData.manifest && modelData.manifest.desktopWidget) || ({})
                            x: cfg.x !== undefined ? Number(cfg.x) : 40
                            y: cfg.y !== undefined ? Number(cfg.y) : 40
                            width: cfg.width !== undefined ? Math.max(40, Number(cfg.width)) : 280
                            height: cfg.height !== undefined ? Math.max(40, Number(cfg.height)) : 160
                            z: 6
                            descriptor: modelData
                            entryUrl: modelData.desktopEntryUrl
                            fillItem: true
                        }
                    }

                    Rectangle {
                        visible: w.marqueeActive
                        x: Math.min(w.mqX0, w.mqX1); y: Math.min(w.mqY0, w.mqY1)
                        width: Math.abs(w.mqX1 - w.mqX0); height: Math.abs(w.mqY1 - w.mqY0)
                        radius: 4
                        color: Qt.rgba(1, 1, 1, 0.12)
                        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.45)
                        z: 5
                    }

                    MouseArea {
                        anchors.fill: parent
                        z: 55
                        visible: w.sheetOpen
                        enabled: w.sheetOpen && !root.picking
                        acceptedButtons: Qt.AllButtons
                        onPressed: {
                            if (inlineRename.open) inlineRename.commit();
                            else w.closeSheets();
                        }
                    }

                    Rectangle {
                        id: inlineRename
                        z: 60
                        property bool open: false
                        property var item: null
                        readonly property var place: (item && w.layoutMap[item.name]) ? w.layoutMap[item.name] : null
                        readonly property bool isPicture: item !== null && item.kind === "Image"
                        readonly property int iconH: isPicture ? Math.round(w.iconSize * 0.68) : w.iconSize
                        readonly property int boxH: iconH + 10

                        visible: open && place !== null
                        width: Math.max(Math.min(w.cellW, 120), Math.min(240, Math.ceil(renameInput.contentWidth) + 18))
                        height: Math.max(22, Math.ceil(renameInput.contentHeight) + 6)
                        x: place ? Math.max(8, Math.min(w.width - width - 8, Math.round(place.x + w.cellW / 2 - width / 2))) : 0
                        y: place ? Math.round(place.y + 3 + boxH + 1) : 0
                        radius: 4
                        color: root.darkMode ? "#1e1e22" : "#ffffff"
                        border.width: 2
                        border.color: root.accent

                        function begin(it) {
                            if (!it) return;
                            item = it;
                            renameInput.text = it.name;
                            open = true;
                            Qt.callLater(function () {
                                renameInput.forceActiveFocus();
                                var n = it.name;
                                var dot = (!it.isDir && n.length > 1) ? n.lastIndexOf(".") : -1;
                                if (dot > 0) renameInput.select(0, dot);
                                else renameInput.selectAll();
                            });
                        }
                        function commit() {
                            if (!open) return;
                            var it = item, t = renameInput.text.trim();
                            open = false;
                            item = null;
                            if (it && t !== "" && t !== it.name) desktopFiles.rename(it.path, t);
                        }
                        function cancel() {
                            open = false;
                            item = null;
                        }

                        TextInput {
                            id: renameInput
                            anchors.fill: parent
                            anchors.leftMargin: 6
                            anchors.rightMargin: 6
                            verticalAlignment: TextInput.AlignVCenter
                            horizontalAlignment: TextInput.AlignHCenter
                            color: root.darkMode ? "#ffffff" : "#1c1c1e"
                            selectionColor: root.accent
                            selectedTextColor: "#ffffff"
                            font.family: root.fam
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            clip: true
                            selectByMouse: true
                            onAccepted: inlineRename.commit()
                            Keys.onEscapePressed: (e) => { inlineRename.cancel(); e.accepted = true; }
                        }
                    }

                    DesktopPreviewSheet {
                        id: previewSheet
                        app: root
                        dark: root.darkMode
                        fam: root.fam
                        k: root.dock ? root.dock.labelK : 1
                        onPlacementNeeded: w.placeSheet(previewSheet)
                    }

                    PictureSheet {
                        id: picSheet
                        z: 60
                        dark: root.darkMode
                        fam: root.fam
                        k: root.dock ? root.dock.labelK : 1
                        maxW: Math.round(w.width * 0.54) - 2 * pad
                        maxH: Math.round(w.height * 0.58) - headH - footH - pad - Math.round(4 * k)
                        property bool pending: false
                        onCloseRequested: open = false
                        onOpenRequested: {
                            if (!item) return;
                            var target = item;
                            open = false;
                            root.openItem(target);
                        }
                        function begin(it) {
                            item = it;
                            var url = Paths.fileUrl(it.path);
                            pending = true;
                            pendTimer.restart();
                            freeTimer.stop();
                            if (source === url && loaded) { openNow(); return; }
                            if (source === url && status === Image.Error) { fallback(); return; }
                            source = url;
                        }
                        function openNow() {
                            pending = false; pendTimer.stop();
                            w.placeSheet(picSheet);
                            open = true;
                        }
                        function fallback() {
                            var it = item;
                            pending = false; pendTimer.stop();
                            if (it) previewSheet.begin(it);
                        }
                        onPictureReady: if (pending) openNow()
                        onPictureFailed: if (pending) fallback()
                        Timer { id: pendTimer; interval: 3000; onTriggered: picSheet.fallback() }
                        Timer { id: freeTimer; interval: 600; onTriggered: if (!picSheet.open && !picSheet.pending) picSheet.source = "" }
                        onOpenChanged: { if (open) freeTimer.stop(); else freeTimer.restart(); }
                    }

                    DesktopCustomizeSheet {
                        id: glyphSheet
                        app: root
                        dark: root.darkMode
                        fam: root.fam
                        accent: root.accent
                        k: root.dock ? root.dock.labelK : 1
                        onPlacementNeeded: paths => w.placeCustomize(glyphSheet, paths)
                    }

                    DesktopLinkSheet {
                        id: linkSheet
                        app: root
                        dark: root.darkMode
                        fam: root.fam
                        accent: root.accent
                        k: root.dock ? root.dock.labelK : 1
                        onPlacementNeeded: w.placeSheet(linkSheet)
                    }
                }
            }

            PanelWindow {
                id: ctxWin
                screen: screenScope.modelData
                anchors { left: true; right: true; top: true; bottom: true }
                color: "transparent"
                exclusionMode: ExclusionMode.Ignore
                visible: dctx.open || dctx.prog > 0.01
                WlrLayershell.namespace: "lerp-bar"
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: dctx.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
                mask: Region { item: dctx.open ? ctxScrim : null }

                Item {
                    id: ctxRoot
                    anchors.fill: parent
                    focus: dctx.open
                    Keys.onEscapePressed: dctx.item = undefined

                    Connections {
                        target: dctx
                        function onOpenChanged() {
                            if (dctx.open) ctxRoot.forceActiveFocus();
                        }
                    }

                    MouseArea {
                        id: ctxScrim
                        anchors.fill: parent
                        enabled: dctx.open
                        acceptedButtons: Qt.AllButtons
                        onPressed: dctx.item = undefined
                    }

                    DesktopContextMenu {
                        id: dctx
                        app: root
                        dark: root.darkMode
                        menuScale: root.dock ? root.dock.labelK : 1
                        menuStyle: root.dock && root.dock.desktopMenuStyle === "tahoe" ? "tahoe" : "lerp"
                        surfaceWidth: w.width
                        surfaceHeight: w.height
                        screenName: screenScope.modelData.name
                        opacity: prog
                        Behavior on prog {
                            NumberAnimation {
                                duration: Settings.bar.reduceMotion === true ? 0 : (dctx.open ? 90 : 60)
                                easing.type: Easing.OutQuad
                            }
                        }
                        onActionRequested: (actionKey, item, sel) => {
                            switch (actionKey) {
                            case "open":      if (item) for (var i = 0; i < sel.length; i++) root.openItem(sel[i]); break;
                            case "info":      if (item) previewSheet.begin(item); break;
                            case "ql":        if (item) { if (item.kind === "Image") picSheet.begin(item); else previewSheet.begin(item); } break;
                            case "rename":    if (item) inlineRename.begin(item); break;
                            case "compress":  if (item) root.compressItems(sel); break;
                            case "duplicate": if (item) root.duplicateItems(sel); break;
                            case "alias":     if (item) root.makeAliases(sel); break;
                            case "link":      linkSheet.begin(); break;
                            case "settings":  Surfaces.openSettings("dock"); break;
                            case "glyph":     glyphSheet.begin(root.dirPaths(sel)); break;
                            case "copy":      if (item) root.copyItems(sel); break;
                            case "share":     if (item) root.shareItems(sel); break;
                            case "trash":     if (item) root.trashMany(sel.map(function (s) { return s.path; })); break;
                            case "newfolder": root.newFolder(); break;
                            case "wallpaper": Surfaces.openSettings("wallpaper"); break;
                            }
                        }
                    }
                }
            }
        }
    }

    property var appIconNames: ({})
    function appIcon(path) {
        var name = appIconNames[path];
        if (name === undefined) {
            name = desktopFiles.desktopIcon(path);
            if (name !== "") {
                var names = cloneObj(appIconNames);
                names[path] = name;
                appIconNames = names;
            }
        }
        return Icons.src(name === "" || name === undefined ? "application-x-executable" : name, iconSize);
    }
}
