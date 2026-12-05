// Smart Dock hiding: which windows did the system place (tiled, fullscreen, maximized,
// zoomed, or edge-snapped), and does any of them cover the Dock zone of its monitor.
// Windows the user dragged or resized by hand never count, even over the Dock.

var EDGE_TOL = 3;       // hyprlerp keeps an edge tile while its box is within 3 px
var SOFT_MAX_TAG = "lerp-soft-max";

// Logical monitor box from a `j/monitors` entry (x/y are logical, width/height are pixels).
function monitorBox(mon) {
    var s = mon.scale > 0 ? mon.scale : 1, rot = (mon.transform | 0) % 2 === 1;
    var w = (rot ? mon.height : mon.width) / s, h = (rot ? mon.width : mon.height) / s;
    return { x: mon.x, y: mon.y, w: Math.round(w), h: Math.round(h) };
}

// hyprlerp's floating work area: monitor minus reserved (bar, "never" Dock) minus float gaps.
// reserved is [left, top, right, bottom]; gaps are { top, right, bottom, left }.
function floatArea(mon, gaps) {
    var b = monitorBox(mon), r = Array.isArray(mon.reserved) ? mon.reserved : [0, 0, 0, 0];
    var g = gaps || { top: 0, right: 0, bottom: 0, left: 0 };
    var x = b.x + (r[0] | 0) + g.left, y = b.y + (r[1] | 0) + g.top;
    return { x: x, y: y, w: b.x + b.w - (r[2] | 0) - g.right - x, h: b.y + b.h - (r[3] | 0) - g.bottom - y };
}

// Edge-tile boxes that reach the bottom of the work area (left/right halves, bottom quarters),
// with the same rounding as CDefaultFloatingAlgorithm::evaluateEdgeZone.
function snapBoxes(area) {
    var hw = Math.round(area.w / 2), hh = Math.round(area.h / 2);
    return [
        { x: area.x, y: area.y, w: hw, h: area.h },
        { x: area.x + hw, y: area.y, w: area.w - hw, h: area.h },
        { x: area.x, y: area.y + hh, w: hw, h: area.h - hh },
        { x: area.x + hw, y: area.y + hh, w: area.w - hw, h: area.h - hh }
    ];
}

function near(v, lo, hi) { return v >= lo - EDGE_TOL && v <= hi + EDGE_TOL; }

// Client at/size exclude reserved decorations: the border on every side and the title bar on top.
function fitsBox(c, box, deco) {
    var x = c.at[0], y = c.at[1], r = x + c.size[0], btm = y + c.size[1];
    var bw = deco.border, top = y - box.y;
    return near(x - box.x, 0, bw) && near(box.x + box.w - r, 0, bw) && near(box.y + box.h - btm, 0, bw)
        && (near(top, 0, bw) || near(top, deco.titlebar, deco.titlebar + bw));
}

function hasTag(c, tag) {
    var tags = Array.isArray(c.tags) ? c.tags : [];
    for (var i = 0; i < tags.length; i++) if (String(tags[i]).replace(/\*$/, "") === tag) return true;
    return false;
}

// How the system placed this client, or "" when its geometry is the user's.
function placement(c, area, deco) {
    if (!c.floating) return "tiled";
    if ((c.fullscreen | 0) !== 0) return "fullscreen";
    if (hasTag(c, SOFT_MAX_TAG)) return "zoomed";
    if (!c.at || !c.size || !area || area.w <= 0 || area.h <= 0) return "";
    var boxes = snapBoxes(area);
    for (var i = 0; i < boxes.length; i++) if (fitsBox(c, boxes[i], deco)) return "snapped";
    return "";
}

// Map of monitor name -> true while a system-placed window on its active (or special)
// workspace reaches into that monitor's Dock zone. opts: { gaps, deco, zoneFor(name), smart(name) }.
// `floaters` counts free floating windows on smart monitors; they may be snapped at any moment,
// and Hyprland emits no event for that, so the caller polls while it is non-zero.
function busyMonitors(monitors, clients, opts) {
    var busy = ({}), floaters = 0;
    monitors = Array.isArray(monitors) ? monitors : [];
    clients = Array.isArray(clients) ? clients : [];
    for (var mi = 0; mi < monitors.length; mi++) {
        var mon = monitors[mi];
        if (!mon || mon.id === undefined || !mon.name || !opts.smart(mon.name)) continue;
        var ids = [mon.activeWorkspace && mon.activeWorkspace.id !== undefined ? mon.activeWorkspace.id : -999];
        if (mon.specialWorkspace && mon.specialWorkspace.id !== undefined && mon.specialWorkspace.id !== 0) ids.push(mon.specialWorkspace.id);
        var area = floatArea(mon, opts.gaps), box = monitorBox(mon);
        var zoneTop = box.y + box.h - opts.zoneFor(mon.name);
        for (var ci = 0; ci < clients.length; ci++) {
            var cl = clients[ci];
            if (!cl || !cl.mapped || cl.hidden || cl.minimized === true || cl.monitor !== mon.id
                || !cl.workspace || ids.indexOf(cl.workspace.id) < 0) continue;
            var how = placement(cl, area, opts.deco);
            if (how === "" || how === "snapped") floaters++;
            if (how === "" || busy[mon.name]) continue;
            var bottom = cl.at && cl.size ? cl.at[1] + cl.size[1] : box.y + box.h;
            if (how === "fullscreen" || bottom > zoneTop) busy[mon.name] = true;
        }
    }
    return { busy: busy, floaters: floaters };
}

if (typeof module !== "undefined") module.exports = {
    monitorBox: monitorBox, floatArea: floatArea, snapBoxes: snapBoxes,
    placement: placement, busyMonitors: busyMonitors
};
