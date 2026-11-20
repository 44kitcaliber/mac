.pragma library

var scaleValues = [1, 1.25, 1.5, 1.75, 2];

var _rotationNames = [
    "Normal", "90°", "180°", "270°",
    "Flipped", "Flipped 90°", "Flipped 180°", "Flipped 270°"
];

function isBuiltIn(name) {
    return /^(eDP|LVDS|DSI)/i.test(String(name || ""));
}

function displayName(monitor, fallback) {
    if (!monitor) return fallback || "";
    var desc = String(monitor.description || "").replace(/\s*\(.*\)$/, "").trim();
    if (desc !== "") return desc;
    return isBuiltIn(monitor.name) ? (fallback || monitor.name || "") : String(monitor.name || fallback || "");
}

function wallpaperPath(bar, dock) {
    if (bar && bar.wallpaperPath) return String(bar.wallpaperPath);
    if (dock && dock.wallpaperPath) return String(dock.wallpaperPath);
    return "";
}

function parseModes(monitor) {
    var seen = {};
    var out = [];
    var am = monitor ? (monitor.availableModes || []) : [];
    for (var i = 0; i < am.length; i++) {
        var m = /^(\d+)x(\d+)@([\d.]+)Hz$/.exec(am[i]);
        if (!m) continue;
        var k = m[1] + "x" + m[2] + "@" + parseFloat(m[3]).toFixed(2);
        if (seen[k]) continue;
        seen[k] = true;
        out.push({ w: parseInt(m[1], 10), h: parseInt(m[2], 10), hz: parseFloat(m[3]) });
    }
    return out;
}

function resolutionsFor(modes, monitor) {
    var pref = modes.length > 0 ? (modes[0].w + "x" + modes[0].h) : "";
    var seen = {};
    var out = [];
    for (var i = 0; i < modes.length; i++) {
        var r = modes[i].w + "x" + modes[i].h;
        if (!seen[r]) {
            seen[r] = true;
            out.push({ w: modes[i].w, h: modes[i].h, hz: modes[i].hz, key: r, isDefault: r === pref });
        }
    }
    out.sort(function (a, b) { return b.w * b.h - a.w * a.h; });
    if (monitor) {
        var cur = monitor.width + "x" + monitor.height;
        if (cur !== "" && !seen[cur]) {
            out.unshift({
                w: monitor.width, h: monitor.height, hz: monitor.refreshRate,
                key: cur, isDefault: false, custom: true
            });
        }
    }
    return out;
}

function ratesFor(modes, resKey, monitor) {
    var out = [];
    for (var i = 0; i < modes.length; i++) {
        if (modes[i].w + "x" + modes[i].h === resKey) {
            var h = Math.round(modes[i].hz);
            if (out.indexOf(h) < 0) out.push(h);
        }
    }
    out.sort(function (a, b) { return b - a; });
    if (out.length === 0 && monitor) out.push(Math.round(monitor.refreshRate));
    return out;
}

function scaleIndex(monitor) {
    var v = monitor ? Number(monitor.scale) : 1;
    var best = 0;
    var dist = Infinity;
    for (var i = 0; i < scaleValues.length; i++) {
        var d = Math.abs(scaleValues[i] - v);
        if (d < dist) { dist = d; best = i; }
    }
    return best;
}

function bestHz(modes, res, hz) {
    var best = null;
    for (var i = 0; i < modes.length; i++) {
        if (modes[i].w + "x" + modes[i].h === res
                && (best === null || Math.abs(modes[i].hz - hz) < Math.abs(best - hz)))
            best = modes[i].hz;
    }
    return best === null ? hz : best;
}

function rotationName(t) {
    return _rotationNames[Number(t) || 0] || "Normal";
}
