// Dock folder stack "Fan" (Dock at the bottom), ported from WacOS rust-teste/shell/src/pilhas.rs
// (gitlab.com/renzyx/WacOS 8ffa35d, used with the author's permission).
// Logical px. The anchor is the stack tile's centre x, 4 px above the top of the Dock background.
// Slot 0 sits nearest the Dock; slot n (after n files) is the "Open in Files" button.

var ITEM = 56;              // slot pitch
var ICON = 46;
var BOTTOM = 18;            // anchor to slot 0's lower edge
var TOP_ROOM = 30;          // kept free above the top slot
var MAX_FILES = 10;
var CURVE = 0.9;            // slot n is CURVE * n^2 right of the anchor
var EDGE = 6;               // the arc closes near the screen's right edge so the top slot stays on screen
var LABEL_H = 22;
var LABEL_GAP = 10;         // label's right edge to the icon
var LABEL_PAD_L = 11;
var LABEL_PAD_R = 9;
var LABEL_MAX_W = 260;
var LABEL_FONT = 11.5;
var BUTTON_R = 17;
var FROM_DY = 10;           // items rise from inside the tile
var FROM_SCALE = 0.35;
var STAGGER_S = 0.022;
var SPRING_RESPONSE = 0.34;
var SPRING_DAMPING = 0.82;
var CLOSE_MS = 160;
var OPEN_SETTLE_MS = 380;

function capacity(anchorY, workTop) {
    var room = anchorY - workTop - BOTTOM - TOP_ROOM;
    return Math.max(1, Math.min(MAX_FILES, Math.floor(room / ITEM) - 1));
}

// n files; room is the space from the anchor to the screen's right edge.
function curve(n, room) {
    if (n < 1) return CURVE;
    return Math.max(0, Math.min(CURVE, (room - ICON / 2 - EDGE) / (n * n)));
}

// Centre x of a Dock tile in the Dock surface: the Row slot plus the cell's drag/pin translation.
// Read inside a binding, so the fan follows every x/width change of the tile (magnification included).
function tileCenterX(dockX, rowX, cell) {
    return dockX + rowX + cell.x + (cell.dx || 0) + (cell.pinShift || 0) + cell.width / 2;
}

function center(i, anchorX, anchorY, k) {
    return { x: anchorX + k * i * i, y: anchorY - BOTTOM - (i + 0.5) * ITEM };
}

function spring(t, response, damping) {
    if (t <= 0) return 0;
    var w = 2 * Math.PI / response;
    if (damping >= 1) return 1 - (1 + w * t) * Math.exp(-w * t);
    var wd = w * Math.sqrt(1 - damping * damping);
    return 1 - Math.exp(-damping * w * t) * (Math.cos(wd * t) + damping * w / wd * Math.sin(wd * t));
}

// Opening: each slot rises on its own spring, a little after the one below. Closing: all fall back together.
function progress(i, ms, closing) {
    if (closing) {
        var u = Math.min(1, Math.max(0, ms) / CLOSE_MS);
        return 1 - u * u;
    }
    return spring(ms / 1000 - i * STAGGER_S, SPRING_RESPONSE, SPRING_DAMPING);
}

function settled(ms, n, closing) {
    return closing ? ms > CLOSE_MS + 10 : ms > OPEN_SETTLE_MS + n * STAGGER_S * 1000;
}

function labelWidth(textW) {
    return Math.min(LABEL_MAX_W, textW + LABEL_PAD_L + LABEL_PAD_R + 2);
}

// Slot whose row (label through icon) holds the point: 0..n-1 files, n the button, -1 none.
function hit(x, y, anchorX, anchorY, k, labelWidths) {
    for (var i = 0; i < labelWidths.length; i++) {
        var c = center(i, anchorX, anchorY, k);
        var left = c.x - ICON / 2 - LABEL_GAP - labelWidths[i];
        if (y >= c.y - ITEM / 2 && y < c.y + ITEM / 2 && x >= left && x < c.x + ICON / 2) return i;
    }
    return -1;
}

if (typeof module !== "undefined") {
    module.exports = {
        ITEM: ITEM, ICON: ICON, BOTTOM: BOTTOM, MAX_FILES: MAX_FILES, CURVE: CURVE, CLOSE_MS: CLOSE_MS,
        LABEL_GAP: LABEL_GAP, LABEL_MAX_W: LABEL_MAX_W,
        capacity: capacity, curve: curve, tileCenterX: tileCenterX, center: center, spring: spring, progress: progress,
        settled: settled, labelWidth: labelWidth, hit: hit
    };
}
