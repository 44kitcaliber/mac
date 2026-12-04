.pragma library

function clamp(v, lo, hi) {
    return Math.max(lo, Math.min(hi, v));
}

// Same formula as Bar.qml: Wayland already scales logical pixels for DPI, so
// screens >= 1024x600 stay at 1.0x and smaller ones scale down with manual override.
function uiScale(width, height, uiScaleAuto, uiScaleManual) {
    var w = width > 0 ? width : 1920;
    var h = height > 0 ? height : 1080;
    var autoOn = uiScaleAuto !== false;
    var manual = (typeof uiScaleManual === "number" && isFinite(uiScaleManual) && uiScaleManual > 0)
        ? uiScaleManual : 1.0;
    var autoScale = clamp(Math.min(w / 1024, h / 600), 0.7, 1.0);
    return clamp((autoOn ? autoScale : 1.0) * manual, 0.5, 1.25);
}

function clockTopY(height, u) {
    var h = height > 0 ? height : 1080;
    return Math.round(clamp(h * 0.072, 42 * u, 124 * u));
}

function loginBottomMargin(height, u) {
    var h = height > 0 ? height : 1080;
    return Math.round(clamp(h * 0.055, 22 * u, 74 * u));
}

function mediaGapTop(height, u) {
    var h = height > 0 ? height : 1080;
    return Math.round(clamp(h * 0.018, 12 * u, 22 * u));
}

function mediaGapBottom(height, u) {
    var h = height > 0 ? height : 1080;
    return Math.round(clamp(h * 0.02, 12 * u, 26 * u));
}

function artGap(height, u) {
    var h = height > 0 ? height : 1080;
    return Math.round(clamp(h * 0.02, 14 * u, 24 * u));
}

function clockBasePx(width, height, u, ckBase) {
    var w = width > 0 ? width : 1920;
    var h = height > 0 ? height : 1080;
    // Cap by height and width ("23:59" is ~2.75x pixelSize wide) so compact or portrait screens do not clip.
    return Math.max(56 * u, Math.min(ckBase * u, h * 0.175, w * 0.26));
}

function mediaWidth(width, u) {
    var w = width > 0 ? width : 1920;
    return Math.min(372 * u, Math.max(240 * u, w - 40 * u));
}

function rightColWidth(width, u) {
    var w = width > 0 ? width : 1920;
    return Math.min(340 * u, Math.max(220 * u, w - 36 * u));
}

function rightColCollidesClock(width, clockWidth, rightColW, u) {
    var w = width > 0 ? width : 1920;
    return (w / 2 + clockWidth / 2 + 16 * u) > (w - rightColW - 18 * u);
}

// Shrink expanded album art when vertical room is tight so clock, art, bubble and login stay clear.
function bigArtSize(height, u, mediaW, clockTop, dateH, squashedClockPx, loginH, loginBottom, mediaExpandedH) {
    var h = height > 0 ? height : 1080;
    var topGap = mediaGapTop(h, u);
    var gap = artGap(h, u);
    var bottomGap = mediaGapBottom(h, u);
    var squashedClockH = Math.max(0, dateH - 14 * u + squashedClockPx * 1.35);
    var avail = (h - loginBottom - loginH) - (clockTop + squashedClockH) - topGap - gap - mediaExpandedH - bottomGap;
    return Math.max(72 * u, Math.min(mediaW, avail));
}
