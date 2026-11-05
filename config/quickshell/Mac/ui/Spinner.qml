import QtQuick

Item {
    id: root

    property int size: 18
    property color color: Theme.colors.text2
    property string label: ""
    property string description: ""
    property bool running: true

    readonly property bool active: running && visible && !Theme.reduceMotion

    // Latches the first start so later stops pause instead of restarting.
    property bool _hasRun: false

    onActiveChanged: if (active) _hasRun = true
    Component.onCompleted: if (active) _hasRun = true

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    Accessible.role: Accessible.ProgressBar
    Accessible.name: label || "Loading"
    Accessible.description: description
    Accessible.ignored: !running

    // Pause holds the angle; restarting a stopped animation returns to zero.
    NumberAnimation on rotation {
        from: 0
        to: 360
        duration: Theme.slow * 3
        loops: Animation.Infinite
        running: root.active || root._hasRun
        paused: root._hasRun && !root.active
    }

    Canvas {
        id: canvas
        anchors.fill: parent

        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            ctx.clearRect(0, 0, canvas.width, canvas.height);
            var stroke = Math.max(1.5, root.size * 0.12);
            var radius = Math.max(0, root.size / 2 - stroke);
            var center = root.size / 2;
            ctx.lineWidth = stroke;
            ctx.lineCap = "round";
            ctx.strokeStyle = root.color;
            ctx.beginPath();
            ctx.arc(center, center, radius, -Math.PI / 2, -Math.PI / 2 + 252 * Math.PI / 180);
            ctx.stroke();
        }

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
    }

    onSizeChanged: canvas.requestPaint()
    onColorChanged: canvas.requestPaint()
}
