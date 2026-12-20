import QtQuick
import Quickshell
import Quickshell.Io
import Lerp.Core
import Lerp.Files
import ".."
import "../DockStackSort.js" as DockStackSort

Scope {
    id: folders

    required property var host

    property string stackPath: ""
    property var stackFiles: []
    property int stackTotal: 0
    property bool stackReady: false
    property var pinnedPathInfo: ({})

    readonly property int listMenuMax: 40
    readonly property int listMenuDepth: 3
    readonly property string stackListScript: 'for f in "$1"/*; do [ -e "$f" ] && exec stat -L --printf "%F\\t%W\\t%Y\\t%n\\n" -- "$1"/*; done; exit 0'

    Process {
        id: stackProc
        property bool keep: false
        stdout: StdioCollector {
            onStreamFinished: {
                var all = DockStackSort.parse(text);
                var out = [], files = DockStackSort.sorted(all, DockStackSort.modeOf(folders.host.stackSort, folders.stackPath));
                var known = ({});
                if (stackProc.keep) for (var k = 0; k < folders.stackFiles.length; k++) known[folders.stackFiles[k].path] = folders.stackFiles[k];
                for (var i = 0; i < files.length; i++) {
                    var p = folders.stackPath + "/" + files[i].name, old = known[p];
                    var icon = old && old.mtime === files[i].mtime && old.isDir === files[i].isDir ? old.icon : folders.stackIconFor(p, files[i].isDir);
                    out.push({ name: files[i].name, path: p, isDir: files[i].isDir, mtime: files[i].mtime, icon: icon });
                }
                folders.stackTotal = all.length;
                folders.stackReady = true;
                if (stackProc.keep && folders.sameStack(out, folders.stackFiles)) return;
                folders.stackFiles = out;
            }
        }
    }

    Process {
        id: subProc
        property string path: ""
        property var done: null
        stdout: StdioCollector {
            onStreamFinished: {
                var cb = subProc.done;
                subProc.done = null;
                if (cb) cb(DockStackSort.sorted(DockStackSort.parse(text), DockStackSort.modeOf(folders.host.stackSort, subProc.path), folders.listMenuMax));
            }
        }
    }

    function sameStack(a, b) {
        if (!b || a.length !== b.length) return false;
        for (var i = 0; i < a.length; i++)
            if (a[i].path !== b[i].path || a[i].mtime !== b[i].mtime) return false;
        return true;
    }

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

    function loadStack(path, keep) {
        path = host.expandPath(path);
        if (!path) return;
        if (keep === true && stackProc.running) return;
        stackProc.keep = keep === true && path === stackPath;
        if (!stackProc.keep) { stackFiles = []; stackTotal = 0; stackReady = false; }
        stackPath = path;
        stackProc.running = false;
        stackProc.command = ["sh", "-c", stackListScript, "sh", path];
        stackProc.running = true;
    }

    function openStackEntry(e) {
        if (!e) return;
        if (e.isDir) Surfaces.openFiles(e.path);
        else DesktopToolsService.openPath(e.path);
    }

    function stackEntryMenu(e) {
        var m = [];
        if (!e) return m;
        var parent = e.path.replace(/\/[^\/]*$/, "") || "/";
        m.push({ kind: "item", label: I18n.tr("Open"), run: function () { folders.openStackEntry(e); } });
        m.push({ kind: "item", label: I18n.tr("Show in Enclosing Folder"), run: function () { Surfaces.openFiles(parent); } });
        m.push({ kind: "sep" });
        m.push({ kind: "item", label: I18n.tr("Move to Trash"), keepOpen: true, run: function () {
            Trash.trash([e.path]);
            folders.host.trashCheck();
            AppHelpers.playSound("trash", 0.7);
            folders.loadStack(folders.stackPath, true);
        } });
        m.push({ kind: "sep" });
        m.push({ kind: "item", label: I18n.tr("Copy") + " \u201C" + e.name + "\u201D", run: function () {
            Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | wl-copy", "sh", e.path]);
        } });
        return m;
    }

    function stackOptionsMenu(path) {
        var sortNow = DockStackSort.modeOf(host.stackSort, path), viewNow = DockStackSort.viewOf(host.stackViewAs, path);
        var sorts = [], views = [];
        DockStackSort.MODES.forEach(function (mode) {
            sorts.push({ kind: "item", label: (mode === sortNow ? "\u2713  " : "") + I18n.tr(DockStackSort.LABELS[mode]), run: function () { folders.setStackSort(path, mode); } });
        });
        DockStackSort.VIEWS.forEach(function (v) {
            views.push({ kind: "item", label: (v === viewNow ? "\u2713  " : "") + I18n.tr(DockStackSort.VIEW_LABELS[v]), run: function () { folders.setStackViewAs(path, v); } });
        });
        return [
            { kind: "item", label: I18n.tr("Sort by"), children: sorts },
            { kind: "item", label: I18n.tr("View content as"), children: views }
        ];
    }

    function stackViewOf(path) { return DockStackSort.viewOf(host.stackViewAs, host.expandPath(path)); }

    function setStackViewAs(path, v) {
        if (DockStackSort.VIEWS.indexOf(v) < 0) return;
        var next = ({});
        for (var k in host.stackViewAs) if (k !== path) next[k] = host.stackViewAs[k];
        if (v !== DockStackSort.DEFAULT_VIEW) next[path] = v;
        host.stackViewAs = next;
    }

    function setStackSort(path, mode) {
        if (DockStackSort.MODES.indexOf(mode) < 0) return;
        var next = ({});
        for (var k in host.stackSort) if (k !== path) next[k] = host.stackSort[k];
        if (mode !== DockStackSort.DEFAULT_MODE) next[path] = mode;
        host.stackSort = next;
        if (stackPath === path) loadStack(path);
    }

    function menuIconSrc(icon) {
        var s = String(icon || "");
        return s.charAt(0) === "/" ? "file://" + s : host.iconSrc(s, 16);
    }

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

    function listMenuEntries(entries, depth) {
        var m = [];
        entries.forEach(function (e) {
            var icon = e.icon !== undefined ? e.icon : (e.isDir ? folderIconFor(e.path) : listTypeIcon(e.path));
            var row = { kind: "item", label: e.name, icon: menuIconSrc(icon), run: function () { folders.openStackEntry(e); } };
            if (e.isDir && depth < listMenuDepth) row.children = function (done) { folders.listSubmenu(e.path, depth + 1, done); };
            m.push(row);
        });
        return m;
    }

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

    function pinFolder(p) {
        p = host.expandPath(p);
        if (p !== "" && host.pinnedFolders.indexOf(p) < 0)
            host.pinnedFolders = host.pinnedFolders.concat([p]);
    }

    function unpinFolder(p) {
        if (!p) return;
        if (host.stackSort[p] !== undefined) setStackSort(p, DockStackSort.DEFAULT_MODE);
        if (host.stackViewAs[p] !== undefined) setStackViewAs(p, DockStackSort.DEFAULT_VIEW);
        var clean = String(p).replace(/\/+$/, "") || "/", arr = Array.isArray(host.pinnedFolders) ? host.pinnedFolders : [], out = [];
        for (var i = 0; i < arr.length; i++) {
            var c = String(arr[i]).replace(/\/+$/, "") || "/";
            if (c !== clean && arr[i] !== p) out.push(arr[i]);
        }
        host.pinnedFolders = out;
        host.rebuild();
    }

    function openPinnedFile(p) {
        if (p) Quickshell.execDetached(["xdg-open", String(p)]);
    }

    function typeIcon(icon, generic) { return icon || generic || "text-x-generic"; }

    function probePinnedPaths() {
        var info = ({});
        for (var i = 0; i < host.pinnedFolders.length; i++)
            info[host.pinnedFolders[i]] = host.describePath(host.pinnedFolders[i]);
        pinnedPathInfo = info;
    }

    function probeDragUrls(urls) {
        var m = ({});
        for (var k in pinnedPathInfo) m[k] = pinnedPathInfo[k];
        var arr = host.urlArray(urls);
        for (var i = 0; i < arr.length; i++) {
            var p = host.urlToPath(arr[i]);
            if (p !== "") m[p] = host.describePath(p);
        }
        pinnedPathInfo = m;
    }

    function applyThumbnailReady(path, thumb) {
        stackThumbReady(path, thumb);
        if (!pinnedPathInfo[path]) return;
        var next = ({});
        for (var k in pinnedPathInfo) next[k] = pinnedPathInfo[k];
        next[path] = { kind: "f", icon: thumb };
        pinnedPathInfo = next;
        host.rebuild();
    }

    FolderPicker {
        id: folderPick
        onPicked: p => folders.pinFolder(p)
    }

    function pickFolderToPin(cb) { folderPick.pick(cb); }
}
