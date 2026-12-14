// Liquid window-button disc (contact shadow, glass face, rim) matching the compositor title-bar plugin.
import QtQuick
import QtQuick.Window

Item {
    id: d
    property real diameter: 14
    property color tint: Theme.windowButtons.close
    property bool active: true

    readonly property real pad: Math.max(2, diameter / 5)
    readonly property real dpr: d.Window.window ? d.Window.window.devicePixelRatio : 1
    // Supersample the Canvas so the disc edge and rim stay crisp at fractional scaling.
    readonly property real pxScale: Math.max(3, Math.ceil(d.dpr * 2))
    width: diameter + 2 * pad
    height: width

    onDiameterChanged: cv.requestPaint()
    onTintChanged: cv.requestPaint()
    onActiveChanged: cv.requestPaint()
    onWidthChanged: cv.requestPaint()
    onPxScaleChanged: cv.requestPaint()

    function rgba(r, g, b, a) {
        return "rgba(" + Math.round(r * 255) + "," + Math.round(g * 255) + "," + Math.round(b * 255) + "," + a + ")";
    }

    Canvas {
        id: cv
        width: Math.max(1, Math.ceil(d.width * d.pxScale))
        height: Math.max(1, Math.ceil(d.height * d.pxScale))
        scale: 1 / d.pxScale
        transformOrigin: Item.TopLeft
        smooth: true
        antialiasing: true
        renderTarget: Canvas.Image

        onPaint: {
            var c = getContext("2d");
            c.reset();
            c.clearRect(0, 0, width, height);
            var s = d.pxScale;
            c.scale(s, s);
            var dim = d.width, centre = dim / 2;
            var radius = d.diameter / 2 - 0.65;
            var r = d.tint.r, g = d.tint.g, b = d.tint.b;

            var shadow = c.createRadialGradient(centre, centre + 0.9, radius * 0.65, centre, centre + 0.9, radius + d.pad);
            shadow.addColorStop(0, "rgba(0,0,0," + (d.active ? 0.23 : 0.13) + ")");
            shadow.addColorStop(1, "rgba(0,0,0,0)");
            c.fillStyle = shadow;
            c.beginPath();
            c.arc(centre, centre + 0.9, radius + d.pad, 0, 2 * Math.PI);
            c.fill();

            c.save();
            c.beginPath();
            c.arc(centre, centre, radius, 0, 2 * Math.PI);
            c.clip();
            var face = c.createLinearGradient(0, centre - radius, 0, centre + radius);
            face.addColorStop(0, d.rgba(Math.min(1, r * 0.64 + 0.36), Math.min(1, g * 0.64 + 0.36), Math.min(1, b * 0.64 + 0.36), d.active ? 0.96 : 0.62));
            face.addColorStop(0.48, d.rgba(r, g, b, d.active ? 0.94 : 0.48));
            face.addColorStop(1, d.rgba(r * 0.78, g * 0.78, b * 0.78, d.active ? 0.96 : 0.55));
            c.fillStyle = face;
            c.fillRect(0, 0, dim, dim);
            c.restore();

            c.beginPath();
            c.arc(centre, centre, radius, 0, 2 * Math.PI);
            c.lineWidth = Math.max(0.8, d.diameter * 0.065);
            c.strokeStyle = d.active
                ? d.rgba(r * 0.52, g * 0.52, b * 0.52, 0.49)
                : d.rgba(0.57, 0.57, 0.60, 0.26);
            c.stroke();
        }
    }
}
