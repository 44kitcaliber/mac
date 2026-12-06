// Smart Dock hiding: the compositor (hyprlerp) reports how it placed each window in
// `j/clients` ("placement") and announces changes with `windowplacement>>ADDRESS,PLACEMENT`.
// Windows the user dragged or resized by hand have an empty placement and never count.

// Placements that reach the bottom of the work area, where the Dock sits. Top quarters do not.
var REACHES_BOTTOM = ({
    "left-half": true, "right-half": true, "bottom-left-quarter": true, "bottom-right-quarter": true,
    "maximized": true, "fullscreen": true
});

// Logical monitor box from a `j/monitors` entry (x/y are logical, width/height are pixels).
function monitorBox(mon) {
    var s = mon.scale > 0 ? mon.scale : 1, rot = (mon.transform | 0) % 2 === 1;
    var w = (rot ? mon.height : mon.width) / s, h = (rot ? mon.width : mon.height) / s;
    return { x: mon.x, y: mon.y, w: Math.round(w), h: Math.round(h) };
}

// Does this client cover the Dock zone? Layout-tiled windows count only when their tile
// reaches the zone (a top row in a split does not); compositor placements answer directly.
function coversDock(c, zoneTop) {
    var how = typeof c.placement === "string" ? c.placement : "";
    if (REACHES_BOTTOM[how] === true) return true;
    if (how !== "tiled" || !c.at || !c.size) return false;
    return c.at[1] + c.size[1] > zoneTop;
}

// Map of monitor name -> true while a system-placed window on its active (or special)
// workspace covers that monitor's Dock zone. opts: { zoneFor(name), smart(name) }.
function busyMonitors(monitors, clients, opts) {
    var busy = ({});
    monitors = Array.isArray(monitors) ? monitors : [];
    clients = Array.isArray(clients) ? clients : [];
    for (var mi = 0; mi < monitors.length; mi++) {
        var mon = monitors[mi];
        if (!mon || mon.id === undefined || !mon.name || !opts.smart(mon.name)) continue;
        var ids = [mon.activeWorkspace && mon.activeWorkspace.id !== undefined ? mon.activeWorkspace.id : -999];
        if (mon.specialWorkspace && mon.specialWorkspace.id !== undefined && mon.specialWorkspace.id !== 0) ids.push(mon.specialWorkspace.id);
        var box = monitorBox(mon), zoneTop = box.y + box.h - opts.zoneFor(mon.name);
        for (var ci = 0; ci < clients.length && !busy[mon.name]; ci++) {
            var cl = clients[ci];
            if (!cl || !cl.mapped || cl.hidden || cl.minimized === true || cl.monitor !== mon.id
                || !cl.workspace || ids.indexOf(cl.workspace.id) < 0) continue;
            if (coversDock(cl, zoneTop)) busy[mon.name] = true;
        }
    }
    return busy;
}

// Apply a `windowplacement` event ("ADDRESS,PLACEMENT", address without 0x) to cached
// `j/clients` entries. Returns true when a cached client changed.
function applyPlacementEvent(clients, data) {
    var text = String(data || ""), comma = text.indexOf(",");
    if (comma <= 0 || !Array.isArray(clients)) return false;
    var addr = "0x" + text.slice(0, comma).replace(/^0x/, ""), how = text.slice(comma + 1);
    for (var i = 0; i < clients.length; i++) {
        if (!clients[i] || clients[i].address !== addr) continue;
        if (clients[i].placement === how) return false;
        clients[i].placement = how;
        return true;
    }
    return false;
}

if (typeof module !== "undefined") module.exports = {
    monitorBox: monitorBox, coversDock: coversDock, busyMonitors: busyMonitors, applyPlacementEvent: applyPlacementEvent
};
