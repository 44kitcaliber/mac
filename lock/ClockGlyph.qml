import QtQuick

Canvas {
    id: root

    property string kind: "alarm"
    property color color: "#FF9F0A"

    implicitWidth: 16
    implicitHeight: 16
    antialiasing: true

    onKindChanged: requestPaint()
    onColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        const w = width;
        const h = height;
        if (w <= 0 || h <= 0)
            return;

        ctx.reset();
        ctx.clearRect(0, 0, w, h);

        const side = Math.min(w, h);
        ctx.save();
        ctx.translate((w - side) * 0.5, (h - side) * 0.5);
        ctx.scale(side / 24, side / 24);
        ctx.fillStyle = root.color;
        ctx.strokeStyle = root.color;
        ctx.lineCap = "round";
        ctx.lineJoin = "round";

        if (root.kind === "stopwatch")
            drawStopwatch(ctx);
        else
            drawAlarm(ctx);

        ctx.restore();
    }

    function drawAlarm(ctx) {
        const cx = 12;
        const cy = 13.4;
        const faceR = 7.6;

        ctx.save();
        ctx.translate(5.7, 7.1);
        ctx.rotate(-Math.PI / 4);
        ctx.beginPath();
        ctx.arc(0, 0, 3.6, Math.PI, 0, false);
        ctx.closePath();
        ctx.fill();
        ctx.restore();

        ctx.save();
        ctx.translate(18.3, 7.1);
        ctx.rotate(Math.PI / 4);
        ctx.beginPath();
        ctx.arc(0, 0, 3.6, Math.PI, 0, false);
        ctx.closePath();
        ctx.fill();
        ctx.restore();

        ctx.lineWidth = 2.2;
        ctx.beginPath();
        ctx.moveTo(7.9, 19.7);
        ctx.lineTo(5.6, 22.1);
        ctx.moveTo(16.1, 19.7);
        ctx.lineTo(18.4, 22.1);
        ctx.stroke();

        ctx.beginPath();
        ctx.arc(cx, cy, faceR, 0, Math.PI * 2);
        ctx.fill();

        ctx.globalCompositeOperation = "destination-out";
        ctx.strokeStyle = "#000000";
        ctx.lineWidth = 2.1;
        ctx.beginPath();
        ctx.moveTo(cx, cy - 4.5);
        ctx.lineTo(cx, cy);
        ctx.lineTo(cx + 3.2, cy + 1.9);
        ctx.stroke();
    }

    function drawStopwatch(ctx) {
        const cx = 12;
        const cy = 14.0;
        const dialR = 7.8;

        ctx.lineWidth = 2.4;
        ctx.beginPath();
        ctx.moveTo(9.1, 2.8);
        ctx.lineTo(14.9, 2.8);
        ctx.moveTo(cx, 3.0);
        ctx.lineTo(cx, 6.6);
        ctx.stroke();

        ctx.lineWidth = 2.2;
        ctx.beginPath();
        ctx.moveTo(16.8, 9.2);
        ctx.lineTo(18.9, 7.1);
        ctx.stroke();

        ctx.save();
        ctx.translate(19.0, 7.0);
        ctx.rotate(Math.PI / 4);
        ctx.lineWidth = 2.1;
        ctx.beginPath();
        ctx.moveTo(-1.4, 0);
        ctx.lineTo(1.4, 0);
        ctx.stroke();
        ctx.restore();

        ctx.beginPath();
        ctx.arc(cx, cy, dialR, 0, Math.PI * 2);
        ctx.fill();

        ctx.globalCompositeOperation = "destination-out";
        ctx.fillStyle = "#000000";
        ctx.strokeStyle = "#000000";
        ctx.lineWidth = 2.0;
        ctx.beginPath();
        ctx.moveTo(cx, cy);
        ctx.lineTo(cx, cy - 5.1);
        ctx.stroke();

        ctx.beginPath();
        ctx.arc(cx, cy, 1.55, 0, Math.PI * 2);
        ctx.fill();
    }
}
