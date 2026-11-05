import QtQuick
import QtQuick.Window

Item {
    id: root

    property string kind: "×"
    readonly property real dpr: Window.window ? Window.window.devicePixelRatio : 1
    readonly property int pxScale: Math.max(3, Math.ceil(dpr * 2))

    implicitWidth: 12
    implicitHeight: 12

    onKindChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()
    onPxScaleChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.centerIn: parent
        width: Math.max(1, Math.round(root.width * root.pxScale))
        height: Math.max(1, Math.round(root.height * root.pxScale))
        transformOrigin: Item.Center
        scale: 1 / root.pxScale
        renderTarget: Canvas.Image
        antialiasing: true

        onAvailableChanged: {
            if (available)
                requestPaint();
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const s = Math.min(root.width, root.height);
            if (s <= 0 || width <= 0 || height <= 0)
                return;

            ctx.translate((width - s * root.pxScale) / 2, (height - s * root.pxScale) / 2);
            ctx.scale((s * root.pxScale) / 12, (s * root.pxScale) / 12);
            ctx.lineCap = "round";
            ctx.lineJoin = "round";

            if (root.kind === "×") {
                ctx.strokeStyle = "#4D0000";
                ctx.lineWidth = 1.35;
                ctx.beginPath();
                ctx.moveTo(3.4, 3.4);
                ctx.lineTo(8.6, 8.6);
                ctx.moveTo(8.6, 3.4);
                ctx.lineTo(3.4, 8.6);
                ctx.stroke();
            } else if (root.kind === "−") {
                ctx.strokeStyle = "#6B4500";
                ctx.lineWidth = 1.35;
                ctx.beginPath();
                ctx.moveTo(2.8, 6.0);
                ctx.lineTo(9.2, 6.0);
                ctx.stroke();
            } else {
                ctx.fillStyle = "#004D00";
                ctx.beginPath();
                ctx.moveTo(6.3, 2.8);
                ctx.lineTo(9.2, 2.8);
                ctx.lineTo(9.2, 5.7);
                ctx.closePath();
                ctx.fill();

                ctx.beginPath();
                ctx.moveTo(2.8, 6.3);
                ctx.lineTo(2.8, 9.2);
                ctx.lineTo(5.7, 9.2);
                ctx.closePath();
                ctx.fill();
            }
        }
    }
}
