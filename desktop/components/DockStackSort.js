// Dock folder stack listing order and view, as in macOS's stack "Sort by" and "View content as" menus.

var MODES = ["name", "dateAdded", "dateModified", "dateCreated", "kind"];
var LABELS = { name: "Name", dateAdded: "Date Added", dateModified: "Date Modified", dateCreated: "Date Created", kind: "Kind" };
var DEFAULT_MODE = "dateAdded";
// Entries the stack builds (icons, thumbnails): the Grid scrolls through these, the Fan shows what fits.
// The "N More in Files" count uses the full listing, not this cap.
var LIMIT = 200;
var VIEWS = ["auto", "fan", "grid", "list"];
var VIEW_LABELS = { auto: "Automatic", fan: "Fan", grid: "Grid", list: "List" };
var DEFAULT_VIEW = "auto";
// Downloads still in progress join the stack once they finish (WacOS pilhas.rs PARCIAIS).
var PARTIAL_RE = /\.(crdownload|part|partial|download|opdownload|tmp|!ut)$/i;

function modeOf(map, path) {
    var m = map && typeof map === "object" ? map[path] : undefined;
    return MODES.indexOf(m) >= 0 ? m : DEFAULT_MODE;
}

function viewOf(map, path) {
    var v = map && typeof map === "object" ? map[path] : undefined;
    return VIEWS.indexOf(v) >= 0 ? v : DEFAULT_VIEW;
}

// Lines from `stat -L --printf '%F\t%W\t%Y\t%n\n'`; %W is 0 where the filesystem has no birth time.
function parse(text) {
    var out = [], lines = String(text || "").split("\n");
    for (var i = 0; i < lines.length; i++) {
        var f = lines[i].split("\t");
        if (f.length < 4) continue;
        var full = f.slice(3).join("\t"), name = full.substring(full.lastIndexOf("/") + 1);
        if (name === "" || name.charAt(0) === ".") continue;
        var mtime = Number(f[2]) || 0, birth = Number(f[1]) || 0;
        var isDir = f[0] === "directory";
        if (!isDir && PARTIAL_RE.test(name)) continue;
        out.push({ name: name, isDir: isDir, mtime: mtime, birth: birth > 0 ? birth : mtime });
    }
    return out;
}

function extOf(e) {
    if (e.isDir) return "";
    var dot = e.name.lastIndexOf(".");
    return dot > 0 ? e.name.substring(dot + 1).toLowerCase() : "";
}

function byName(a, b) {
    return a.name.localeCompare(b.name, undefined, { numeric: true, sensitivity: "base" }) || (a.name < b.name ? -1 : a.name > b.name ? 1 : 0);
}

// Date Added has no Linux record; birth time (else mtime) is the closest stand-in.
// limit: how many to keep (default LIMIT).
function sorted(entries, mode, limit) {
    var list = (entries || []).slice();
    var cmp;
    if (mode === "name") cmp = byName;
    else if (mode === "kind") cmp = function (a, b) {
        return (a.isDir === b.isDir ? 0 : (a.isDir ? -1 : 1)) || extOf(a).localeCompare(extOf(b)) || byName(a, b);
    };
    else if (mode === "dateModified") cmp = function (a, b) { return (b.mtime - a.mtime) || byName(a, b); };
    else cmp = function (a, b) { return (b.birth - a.birth) || byName(a, b); };
    list.sort(cmp);
    return list.slice(0, limit === undefined ? LIMIT : limit);
}

if (typeof module !== "undefined") {
    module.exports = {
        MODES: MODES, LABELS: LABELS, DEFAULT_MODE: DEFAULT_MODE, LIMIT: LIMIT,
        VIEWS: VIEWS, VIEW_LABELS: VIEW_LABELS, DEFAULT_VIEW: DEFAULT_VIEW,
        modeOf: modeOf, viewOf: viewOf, parse: parse, sorted: sorted
    };
}
