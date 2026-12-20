import QtQuick
import "HelpSearch.js" as HelpSearch

// The Help search's "show me" pointer (Tahoe SCTShowcaseWindow / SCTHelpPointerView): a 100x32 tag
// in a 116x56 box beside the target menu item, tip toward the item. It pops (scale 1 -> 1.1 -> 1
// over 0.2 s), then after 1/6 s bobs on a 2 pt circle once every 1.667 s at 15 fps.
// Original artwork drawn on a Canvas; colours follow the measured dark/aqua variants.
Item {
    id: ptr

    required property var host
    property bool active: false
    // Item rect in panel coordinates.
    property real itemLeft: 0
    property real itemRight: 0
    property real itemMidY: 0
    property real screenWidth: 0
    // Help menu rect (panel coordinates) the pointer should not cover when the other side is free.
    property var avoid: null
    readonly property real s: host.barPopupScale
    readonly property var place: HelpSearch.pointerPlacement(itemLeft / s, itemRight / s, itemMidY / s, screenWidth / s,
        avoid ? { x: avoid.x / s, y: avoid.y / s, w: avoid.w / s, h: avoid.h / s } : null)
    readonly property bool toRight: place.right
    readonly property bool dark: host.panelDarkMode
    readonly property bool defaultAccent: String(host.accent).toLowerCase() === "#0a84ff"
    readonly property color fillCol: dark ? "#FFFFFF" : (defaultAccent ? Qt.rgba(0, 0.412, 0.851, 1) : host.accent)
    readonly property color edgeCol: dark ? Qt.rgba(0.098, 0.098, 0.098, 1) : "#FFFFFF"

    property real t: 0
    property double t0: 0
    readonly property var off: host.reduceMotion ? HelpSearch.pointerOffset(0.2, toRight) : HelpSearch.pointerOffset(t, toRight)

    z: 12
    visible: active
    x: place.x * s
    y: place.y * s
    width: HelpSearch.POINTER_W
    height: HelpSearch.POINTER_H
    scale: s
    transformOrigin: Item.TopLeft

    function restart() {
        t0 = Date.now();
        t = 0;
    }
    onActiveChanged: if (active) restart()

    Timer {
        running: ptr.active && !ptr.host.reduceMotion
        repeat: true
        // 60 fps for the pop, then the bob's own 15 fps steps.
        interval: ptr.t < 0.4 ? 16 : 66
        onTriggered: ptr.t = (Date.now() - ptr.t0) / 1000
    }

    Canvas {
        id: art
        // Canvas covers the art plus a margin for the drawn shadow.
        readonly property real m: 10
        x: ptr.off.x - m
        y: ptr.off.y - m
        width: HelpSearch.ART_W + 2 * m
        height: HelpSearch.ART_H + 2 * m
        scale: ptr.off.scale
        antialiasing: true
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            ctx.translate(m, m);
            if (!ptr.toRight) {
                ctx.translate(HelpSearch.ART_W, 0);
                ctx.scale(-1, 1);
            }
            // Tag with its tip at the left: 90-degree point (16 long), rounded tail (r 8).
            var w = HelpSearch.ART_W, h = HelpSearch.ART_H, e = 3.5, tip = 16, r = 8;   // the path is the outline's inner edge; strokes of 2e reach the box edge
            function path() {
                ctx.beginPath();
                // 45-degree flanks: the inset tip sits e*sqrt(2) in and the flanks end at y = e.
                var tx = e * Math.SQRT2, fx = tx + tip - e;
                ctx.moveTo(tx, h / 2);
                ctx.lineTo(fx, e);
                ctx.lineTo(w - r, e);
                ctx.arcTo(w - e, e, w - e, r, r - e);
                ctx.lineTo(w - e, h - r);
                ctx.arcTo(w - e, h - e, w - r, h - e, r - e);
                ctx.lineTo(fx, h - e);
                ctx.closePath();
            }
            ctx.lineJoin = "round";
            ctx.save();
            ctx.shadowColor = Qt.rgba(0, 0, 0, 0.5);
            ctx.shadowBlur = 6;
            ctx.shadowOffsetY = 4;
            path();
            ctx.fillStyle = ptr.edgeCol;
            ctx.fill();
            ctx.restore();
            if (!ptr.dark) {
                path();
                ctx.lineWidth = 2 * e + 1;
                ctx.strokeStyle = Qt.rgba(0, 0, 0, 0.19);
                ctx.stroke();
            }
            path();
            ctx.lineWidth = 2 * e;
            ctx.strokeStyle = ptr.edgeCol;
            ctx.stroke();
            path();
            ctx.fillStyle = ptr.fillCol;
            ctx.fill();
        }
    }
    onToRightChanged: art.requestPaint()
    onFillColChanged: art.requestPaint()
    onEdgeColChanged: art.requestPaint()
    onVisibleChanged: if (visible) art.requestPaint()
}
