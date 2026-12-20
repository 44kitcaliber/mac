import QtQuick
import QtQuick.Window
import "CanvasDraw.js" as CD

Item {
    id: tile
    property string tileStyle: "default"    // "default" | "dark" | "clear" | "tinted"
    property bool selected: false
    property string label: ""
    property string description: ""
    property color tint: Theme.accent
    // Clear and Tinted draw their Dark version (graphite glass) when set.
    property bool toneDark: Theme.iconStyleDark
    signal clicked()

    width: 54
    height: 68

    readonly property real iconSize: 40
    readonly property real dpr: tile.Window.window ? tile.Window.window.devicePixelRatio : 1
    readonly property real pxScale: Math.max(3, Math.ceil(tile.dpr * 2))

    activeFocusOnTab: true
    Accessible.role: Accessible.RadioButton
    Accessible.name: label !== "" ? label : tileStyle
    Accessible.description: description
    Accessible.checked: selected
    Accessible.selected: selected
    Accessible.focusable: true
    Accessible.focused: tile.activeFocus
    Accessible.onPressAction: tile.clicked()

    onTileStyleChanged: iconCanvas.requestPaint()
    onTintChanged: iconCanvas.requestPaint()
    onToneDarkChanged: iconCanvas.requestPaint()
    onPxScaleChanged: iconCanvas.requestPaint()

    function cloudPath(c) {
        c.beginPath();
        c.moveTo(11.6, 30.2);
        c.bezierCurveTo(5.6, 30.2, 5.4, 21.0, 11.0, 20.5);
        c.bezierCurveTo(11.6, 12.6, 22.6, 11.8, 24.4, 18.8);
        c.bezierCurveTo(30.4, 18.6, 32.8, 24.2, 30.2, 28.2);
        c.bezierCurveTo(29.0, 29.7, 27.4, 30.2, 25.4, 30.2);
        c.closePath();
    }

    Rectangle {
        id: frame
        anchors.horizontalCenter: parent.horizontalCenter
        y: 0
        width: tile.iconSize + 8
        height: tile.iconSize + 8
        radius: 13.5
        color: "transparent"
        border.width: tile.selected ? 2.5 : 0
        border.color: tile.selected ? Theme.accent : "transparent"

        Item {
            anchors.centerIn: parent
            width: tile.iconSize
            height: tile.iconSize

            Canvas {
                id: iconCanvas
                width: Math.max(1, Math.ceil(tile.iconSize * tile.pxScale))
                height: Math.max(1, Math.ceil(tile.iconSize * tile.pxScale))
                scale: 1 / tile.pxScale
                transformOrigin: Item.TopLeft
                smooth: true
                antialiasing: true
                renderTarget: Canvas.Image

                onPaint: {
                    var c = getContext("2d");
                    c.reset();
                    c.clearRect(0, 0, width, height);
                    c.scale(tile.pxScale, tile.pxScale);

                    var s = tile.iconSize;
                    var mode = tile.tileStyle;
                    var tr = tile.tint.r, tg = tile.tint.g, tb = tile.tint.b;
                    var toneDark = tile.toneDark;

                    c.save();
                    CD.roundRect(c, 0.5, 0.5, s - 1, s - 1, 9.8);
                    c.clip();

                    var bg = c.createLinearGradient(0, 0, 0, s);
                    if (mode === "dark") {
                        bg.addColorStop(0.0, "rgba(38,39,44,1)");
                        bg.addColorStop(1.0, "rgba(11,12,15,1)");
                    } else if (mode === "clear" && toneDark) {
                        bg.addColorStop(0.0, "rgba(58,60,66,0.92)");
                        bg.addColorStop(1.0, "rgba(28,29,33,0.95)");
                    } else if (mode === "clear") {
                        bg.addColorStop(0.0, "rgba(132,134,140,0.92)");
                        bg.addColorStop(1.0, "rgba(96,98,104,0.95)");
                    } else if (mode === "tinted" && toneDark) {
                        bg.addColorStop(0.0, CD.rgba(tr * 0.42, tg * 0.42, tb * 0.42, 1));
                        bg.addColorStop(1.0, CD.rgba(tr * 0.22, tg * 0.22, tb * 0.22, 1));
                    } else if (mode === "tinted") {
                        bg.addColorStop(0.0, CD.rgba(CD.mix(tr, 1, 0.14), CD.mix(tg, 1, 0.14), CD.mix(tb, 1, 0.14), 1));
                        bg.addColorStop(1.0, CD.rgba(tr * 0.78, tg * 0.78, tb * 0.78, 1));
                    } else {
                        bg.addColorStop(0.0, "rgba(42,138,255,1)");
                        bg.addColorStop(0.55, "rgba(32,120,242,1)");
                        bg.addColorStop(1.0, "rgba(24,96,214,1)");
                    }
                    c.fillStyle = bg;
                    c.fillRect(0, 0, s, s);

                    var sunX = 27.0, sunY = 15.6, sunR = 6.2;
                    var sunGrad = c.createLinearGradient(sunX, sunY - sunR, sunX, sunY + sunR);
                    if (mode === "clear") {
                        sunGrad.addColorStop(0.0, "rgba(248,250,254,0.88)");
                        sunGrad.addColorStop(1.0, "rgba(196,200,208,0.55)");
                    } else if (mode === "tinted") {
                        sunGrad.addColorStop(0.0, CD.rgba(CD.mix(tr, 1, 0.72), CD.mix(tg, 1, 0.72), CD.mix(tb, 1, 0.72), 0.90));
                        sunGrad.addColorStop(1.0, CD.rgba(CD.mix(tr, 1, 0.34), CD.mix(tg, 1, 0.34), CD.mix(tb, 1, 0.34), 0.72));
                    } else {
                        sunGrad.addColorStop(0.0, "rgba(255,226,56,1)");
                        sunGrad.addColorStop(1.0, "rgba(252,168,0,1)");
                    }
                    c.fillStyle = sunGrad;
                    c.beginPath();
                    c.arc(sunX, sunY, sunR, 0, Math.PI * 2);
                    c.fill();

                    c.save();
                    c.translate(0, 1.1);
                    tile.cloudPath(c);
                    c.fillStyle = mode === "dark" ? "rgba(0,0,0,0.45)" : "rgba(0,0,0,0.14)";
                    c.fill();
                    c.restore();

                    tile.cloudPath(c);
                    var cloudGrad = c.createLinearGradient(0, 13.2, 0, 29.0);
                    if (mode === "dark") {
                        cloudGrad.addColorStop(0.0, "rgba(238,240,245,0.98)");
                        cloudGrad.addColorStop(0.55, "rgba(148,153,162,0.95)");
                        cloudGrad.addColorStop(1.0, "rgba(68,72,79,0.96)");
                    } else if (mode === "clear") {
                        cloudGrad.addColorStop(0.0, "rgba(255,255,255,0.92)");
                        cloudGrad.addColorStop(0.65, "rgba(224,227,232,0.74)");
                        cloudGrad.addColorStop(1.0, "rgba(186,190,198,0.58)");
                    } else if (mode === "tinted") {
                        cloudGrad.addColorStop(0.0, CD.rgba(CD.mix(tr, 1, 0.76), CD.mix(tg, 1, 0.76), CD.mix(tb, 1, 0.76), 0.90));
                        cloudGrad.addColorStop(0.65, CD.rgba(CD.mix(tr, 1, 0.42), CD.mix(tg, 1, 0.42), CD.mix(tb, 1, 0.42), 0.78));
                        cloudGrad.addColorStop(1.0, CD.rgba(CD.mix(tr, 1, 0.16), CD.mix(tg, 1, 0.16), CD.mix(tb, 1, 0.16), 0.72));
                    } else {
                        cloudGrad.addColorStop(0.0, "rgba(255,255,255,0.99)");
                        cloudGrad.addColorStop(0.68, "rgba(222,239,255,0.96)");
                        cloudGrad.addColorStop(1.0, "rgba(164,205,252,0.94)");
                    }
                    c.fillStyle = cloudGrad;
                    c.fill();

                    if (mode === "clear" || mode === "tinted") {
                        c.strokeStyle = "rgba(255,255,255,0.28)";
                        c.lineWidth = 0.65;
                        c.stroke();
                    }

                    var rim = c.createLinearGradient(0, 0, 0, s);
                    if (mode === "dark") {
                        rim.addColorStop(0.0, "rgba(255,255,255,0.20)");
                        rim.addColorStop(1.0, "rgba(255,255,255,0.06)");
                    } else if (mode === "clear") {
                        rim.addColorStop(0.0, "rgba(255,255,255,0.44)");
                        rim.addColorStop(1.0, "rgba(255,255,255,0.16)");
                    } else {
                        rim.addColorStop(0.0, "rgba(255,255,255,0.34)");
                        rim.addColorStop(1.0, "rgba(0,0,0,0.18)");
                    }
                    CD.roundRect(c, 1.0, 1.0, s - 2.0, s - 2.0, 9.3);
                    c.strokeStyle = rim;
                    c.lineWidth = 1.0;
                    c.stroke();
                    c.restore();
                }
            }
        }
    }

    Text {
        y: 52
        anchors.horizontalCenter: parent.horizontalCenter
        text: tile.label
        color: tile.selected ? Theme.colors.text : Theme.colors.text2
        font.family: Theme.fontForWeight(tile.selected ? Font.DemiBold : Font.Normal, Theme.fontFamily)
        font.weight: tile.selected ? Font.DemiBold : Font.Normal
        font.pixelSize: Theme.type.footnote
    }

    FocusRing {
        target: tile
        x: frame.x - 2
        y: frame.y - 2
        width: frame.width + 4
        height: frame.height + 4
        radius: 15
        lineWidth: 2
        ringOpacity: 0.8
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: { tile.forceActiveFocus(); tile.clicked(); }
    }

    Keys.onReturnPressed: tile.clicked()
    Keys.onEnterPressed: tile.clicked()
    Keys.onSpacePressed: tile.clicked()
}
