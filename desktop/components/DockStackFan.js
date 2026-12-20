// Dock folder stack geometry and motion, after macOS Tahoe 26.7.3's Dock (DOCKStackFanLayer,
// DOCKStackFanAnimator, DOCKStackGridLayer): constants and formulas as read from the Dock binary.
// Logical px, y down. "Slots" are the files plus the last button ("Open in Files" / "N More in Files").

var STAGE_K = 0.8;          // the stage is 80 % of the screen minus the menu bar and the Dock

// Stage size: the screen without the menu bar and the Dock, scaled by STAGE_K (truncated).
// side: a left/right Dock takes its thickness off the width instead of the height.
function stage(screenW, screenH, menubarH, dockH, side) {
    var w = screenW - (side ? dockH : 0), h = screenH - menubarH - (side ? 0 : dockH);
    return { w: Math.max(0, Math.floor(STAGE_K * w)), h: Math.max(0, Math.floor(STAGE_K * h)) };
}

// Fan slots that fit the stage height: floor(stageH / 64), no fixed maximum.
function slots(stageH) {
    return Math.max(1, Math.floor(stageH / ITEM));
}

// viewAs: "auto" | "fan" | "grid" | "list". A side Dock always shows a Grid (List stays a menu).
// Automatic picks the Fan only when every file plus the button fits; otherwise the Grid.
function viewFor(viewAs, count, slotCount, side) {
    if (viewAs === "list") return "list";
    if (side || viewAs === "grid") return "grid";
    if (viewAs === "fan") return "fan";
    return count + 1 <= slotCount ? "fan" : "grid";
}

// Files shown in a Fan of slotCount slots, and the count on the last button (0: "Open in Files").
// N counts the hidden files plus the one the button takes: 24 files in 12 slots shows 11 + "13 More".
function fanSplit(count, slotCount) {
    if (count + 1 <= slotCount) return { files: count, more: 0 };
    var shown = Math.max(0, slotCount - 1);
    return { files: shown, more: count - shown };
}

var ITEM = 64;              // item = icon = pitch, no gap
var ICON = 64;
var R = 3000;               // the column bends right along a circle of this radius
var ANCHOR_UP = 58;         // item 0's centre sits this far above the Dock tile's top edge
var EDGE = 6;               // near the screen's right edge the arc flattens to stay this far inside
var LABEL_H = 26;
var LABEL_R = 13;
var LABEL_FONT = 13;
var LABEL_PAD = 13;
var LABEL_GAP = 5;          // pill's near edge to the icon
var LABEL_TEXT_MAX = 500;
var SHADOW_K = 1.5;         // shadow frame 1.5x the item, 15 px lower, opacity 0.4
var SHADOW_DY = 15;
var SHADOW_OPACITY = 0.4;
var DISC = 56;              // the button's material disc inside its 64 px slot
var OPEN_MS = 250;          // CATransaction default duration; Shift slows it to 5 s
var SLOW_MS = 5000;
var FADE_MS = 100;          // collapse: opacity fades over 0.1 s from D - 0.05 s

// Distance of slot i's centre above the anchor (the arc's start, ANCHOR_UP - 32 above the tile top).
function rise(i) {
    return ITEM / 2 + ITEM * i;
}

// Rightward offset of a point `y` above the anchor on the R circle (Dock: 3000 - (int)sqrt(R^2 - y^2)).
function bend(y) {
    return R - Math.floor(Math.sqrt(Math.max(0, R * R - y * y)));
}

// Clockwise tilt in degrees of slot i, the circle's tangent: asin(y / R). With the arc flattened by k
// (0..1) it is the flattened curve's tangent.
function tiltDeg(i, k) {
    var y = rise(i);
    var kk = k === undefined ? 1 : k;
    return Math.atan(kk * y / Math.sqrt(Math.max(1, R * R - y * y))) * 180 / Math.PI;
}

// Arc flattening near the screen's right edge: 1 normally; less when the top slot would leave the screen.
// room: anchor x to the screen's right edge.
function flatten(n, room) {
    if (n < 1) return 1;
    var d = bend(rise(n - 1));
    if (d <= 0) return 1;
    return Math.max(0, Math.min(1, (room - ICON / 2 - EDGE) / d));
}

// The arc's start: tile centre x, ANCHOR_UP - ITEM / 2 above the tile's top edge.
function anchorY(tileTop) {
    return tileTop - ANCHOR_UP + ITEM / 2;
}

function center(i, ax, ay, k) {
    var y = rise(i);
    return { x: ax + (k === undefined ? 1 : k) * bend(y), y: ay - y };
}

// Slot i at arc progress p (0 at the tile, 1 in place): the point moves along the R circle from the
// tile (angle 0) to the slot's angle, so items slide up the same curve they rest on.
function along(i, p, ax, ay, k) {
    var kk = k === undefined ? 1 : k;
    var y = rise(i), phi1 = Math.asin(Math.min(1, y / R)), phi = phi1 * p;
    // The resting x uses the Dock's integer bend; spread that rounding over the move.
    var fix = bend(y) - (R - R * Math.cos(phi1));
    return {
        x: ax + kk * (R - R * Math.cos(phi) + fix * p),
        y: ay - R * Math.sin(phi),
        rot: tiltDeg(i, kk) * p
    };
}

// Core Animation's kCAMediaTimingFunctionEaseInEaseOut: cubic-bezier(0.42, 0, 0.58, 1).
function ease(t) {
    if (t <= 0) return 0;
    if (t >= 1) return 1;
    var x1 = 0.42, x2 = 0.58, u = t;
    for (var it = 0; it < 8; it++) {
        var x = 3 * x1 * u * (1 - u) * (1 - u) + 3 * x2 * u * u * (1 - u) + u * u * u - t;
        var dx = 3 * x1 * (1 - u) * (1 - u) + 6 * (x2 - x1) * u * (1 - u) + 3 * (1 - x2) * u * u;
        if (Math.abs(x) < 1e-6 || dx === 0) break;
        u = Math.max(0, Math.min(1, u - x / dx));
    }
    return 3 * u * u * (1 - u) + u * u * u;
}

// Arc progress at ms into the open (or the close, which runs the open backwards).
function progress(ms, closing, dur) {
    var d = dur || OPEN_MS;
    var p = ease(Math.max(0, ms) / d);
    return closing ? 1 - p : p;
}

// Opacity: equal to the progress while opening; while closing it holds, then fades over FADE_MS from D - 50 ms.
function opacity(ms, closing, dur) {
    var d = dur || OPEN_MS;
    if (!closing) return progress(ms, false, d);
    var start = d - FADE_MS / 2;
    return 1 - Math.max(0, Math.min(1, (ms - start) / FADE_MS));
}

function scaleAt(p) {
    return Math.max(p, 0.001);
}

function settled(ms, closing, dur) {
    var d = dur || OPEN_MS;
    return ms >= (closing ? d + FADE_MS / 2 : d);
}

// Pill width for a measured text width: the text (max 500) plus 13 px each side.
function labelWidth(textW) {
    return Math.ceil(Math.min(textW, LABEL_TEXT_MAX)) + 2 * LABEL_PAD;
}

// Slot whose rotated row (pill, gap and icon) holds the point: 0..n-1 files, n the button, -1 none.
function hit(x, y, ax, ay, k, labelWidths, rtl) {
    for (var i = 0; i < labelWidths.length; i++) {
        var c = center(i, ax, ay, k), t = tiltDeg(i, k) * Math.PI / 180;
        var dx = x - c.x, dy = y - c.y;
        var lx = dx * Math.cos(t) + dy * Math.sin(t), ly = -dx * Math.sin(t) + dy * Math.cos(t);
        if (rtl) lx = -lx;
        if (ly >= -ITEM / 2 && ly < ITEM / 2 && lx < ICON / 2 && lx >= -ICON / 2 - LABEL_GAP - labelWidths[i]) return i;
    }
    return -1;
}

// Centre x of a Dock tile in the Dock surface: the Row slot plus the cell's drag/pin translation.
// Read inside a binding, so the stack follows every x/width change of the tile (magnification included).
function tileCenterX(dockX, rowX, cell) {
    return dockX + rowX + cell.x + (cell.dx || 0) + (cell.pinShift || 0) + cell.width / 2;
}

var GRID_CELL = 128;        // base cell (preferred item size -1)
var GRID_SPACE = 28;        // fit test uses cell + 28; the image is cell - 28
var GRID_LABEL_H = 22;
var GRID_PAD_W = 34;
var GRID_PAD_H = 54;        // with the folder title
var GRID_TITLE_H = 32;      // title strip above the cells (the rest of GRID_PAD_H pads the bottom)
var GRID_SCROLL_W = 8;
var GRID_RADIUS = 26;
var GRID_TAIL_W = 24;
var GRID_TAIL_H = 10;
var GRID_TAIL_R = 5;
var GRID_MARGIN = 30;       // screen margin of the clamped panel
var GRID_LIFT = 11;         // panel bottom above the Dock's edge

// Grid for count files plus the button on a stage. n cells are visible (rows x cols); the rest scrolls.
function grid(count, stageW, stageH) {
    var s = GRID_CELL, total = count + 1;
    var fit = Math.max(1, Math.floor(stageW / (s + GRID_SPACE)) * Math.floor(stageH / (s + GRID_SPACE)));
    var n = Math.min(total, fit);
    var cols = Math.ceil(Math.sqrt(n)), rows = Math.ceil(n / cols);
    var rem = n % cols;
    if (rem > 0 && rem < rows) {
        cols++;
        rows = Math.ceil(n / cols);
    }
    var cw = Math.floor(stageW / cols);
    var cell = Math.max(GRID_SPACE + 16, Math.min(rows * cw <= stageH ? cw : Math.floor(stageH / rows), s));
    var scroll = total > n;
    return {
        n: n, cols: cols, rows: rows, cell: cell, image: cell - GRID_SPACE,
        scroll: scroll, totalRows: Math.ceil(total / cols),
        width: cols * cell + GRID_PAD_W + (scroll ? GRID_SCROLL_W : 0),
        height: rows * cell + GRID_PAD_H
    };
}

// Panel x: centred on the tile, clamped to the screen with 30 px margins.
function gridX(ax, w, screenW) {
    return Math.max(GRID_MARGIN, Math.min(screenW - GRID_MARGIN - w, Math.round(ax - w / 2)));
}

if (typeof module !== "undefined") {
    module.exports = {
        STAGE_K: STAGE_K, ITEM: ITEM, ICON: ICON, R: R, ANCHOR_UP: ANCHOR_UP, EDGE: EDGE,
        LABEL_H: LABEL_H, LABEL_R: LABEL_R, LABEL_FONT: LABEL_FONT, LABEL_PAD: LABEL_PAD, LABEL_GAP: LABEL_GAP,
        LABEL_TEXT_MAX: LABEL_TEXT_MAX, SHADOW_K: SHADOW_K, SHADOW_DY: SHADOW_DY, SHADOW_OPACITY: SHADOW_OPACITY,
        DISC: DISC, OPEN_MS: OPEN_MS, SLOW_MS: SLOW_MS, FADE_MS: FADE_MS,
        GRID_CELL: GRID_CELL, GRID_PAD_W: GRID_PAD_W, GRID_PAD_H: GRID_PAD_H, GRID_MARGIN: GRID_MARGIN,
        GRID_SCROLL_W: GRID_SCROLL_W,
        stage: stage, slots: slots, viewFor: viewFor, fanSplit: fanSplit, rise: rise, bend: bend,
        tiltDeg: tiltDeg, flatten: flatten, anchorY: anchorY, center: center, along: along, ease: ease,
        progress: progress, opacity: opacity, scaleAt: scaleAt, settled: settled, labelWidth: labelWidth,
        hit: hit, tileCenterX: tileCenterX, grid: grid, gridX: gridX
    };
}
