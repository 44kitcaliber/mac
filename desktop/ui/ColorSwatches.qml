pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window

// Owner-owned colour row: emits picked(color) without writing current.
Item {
    id: s
    property var colors: []
    property string current: ""
    property string style: "ring"
    property bool showSelectedName: false
    property string label: "Colour"
    property string description: ""
    signal picked(string color)

    readonly property bool ring: style !== "border"
    readonly property int swatchSize: ring ? 26 : 18
    readonly property int selectedIndex: s.indexOfColor(s.current)
    readonly property string selectedName: {
        if (s.selectedIndex < 0 || !s.colors || s.selectedIndex >= s.colors.length) return "";
        return s.nameOf(s.colors[s.selectedIndex]);
    }
    readonly property real dpr: s.Window.window ? s.Window.window.devicePixelRatio : 1
    readonly property real pxScale: Math.max(3, Math.ceil(s.dpr * 2))

    implicitWidth: row.implicitWidth
    implicitHeight: swatchSize + (showSelectedName ? 18 : 0)
    opacity: enabled ? 1 : 0.45

    activeFocusOnTab: true
    Accessible.role: Accessible.Grouping
    Accessible.name: s.label
    Accessible.description: s.description
    Accessible.focusable: true
    Accessible.focused: s.activeFocus

    function colorOf(m) { return typeof m === "string" ? m : (m && m.c ? m.c : ""); }
    function nameOf(m) { return typeof m === "object" && m && m.name ? String(m.name) : colorOf(m); }
    function isMultiOf(m) {
        if (typeof m === "object" && m && m.multicolor === true) return true;
        return colorOf(m).toLowerCase() === "multicolor";
    }
    function indexOfColor(c) {
        for (var i = 0; i < (s.colors ? s.colors.length : 0); i++)
            if (s.colorOf(s.colors[i]).toLowerCase() === c.toLowerCase()) return i;
        return -1;
    }
    function choose(c) {
        if (c === "") return;
        s.picked(c);
    }
    function step(d) {
        var n = s.colors ? s.colors.length : 0;
        if (n === 0) return;
        var i = s.indexOfColor(s.current);
        i = i < 0 ? (d > 0 ? 0 : n - 1) : (i + d + n) % n;
        s.choose(s.colorOf(s.colors[i]));
    }

    Keys.onLeftPressed: s.step(-1)
    Keys.onRightPressed: s.step(1)
    Keys.onPressed: event => {
        if (event.key !== Qt.Key_Home && event.key !== Qt.Key_End) return;
        event.accepted = true;
        var n = s.colors ? s.colors.length : 0;
        if (n > 0) s.choose(s.colorOf(s.colors[event.key === Qt.Key_Home ? 0 : n - 1]));
    }

    Row {
        id: row
        spacing: 6
        Repeater {
            model: s.colors
            delegate: Item {
                id: sw
                required property var modelData
                readonly property string c: s.colorOf(modelData)
                readonly property string title: s.nameOf(modelData)
                readonly property bool isMulti: s.isMultiOf(modelData)
                readonly property bool sel: s.current.toLowerCase() === c.toLowerCase()
                width: s.swatchSize
                height: width

                Accessible.role: Accessible.RadioButton
                Accessible.name: sw.title
                Accessible.checked: sw.sel
                Accessible.selected: sw.sel
                Accessible.onPressAction: s.choose(sw.c)

                Rectangle {
                    visible: s.ring && !sw.isMulti
                    x: 3; y: 3; width: 20; height: 20; radius: 10
                    color: sw.isMulti ? "transparent" : sw.c
                    border.width: 1
                    border.color: Theme.dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.16)
                }

                Item {
                    visible: s.ring && sw.isMulti
                    x: 3; y: 3; width: 20; height: 20

                    Canvas {
                        id: wheelCanvas
                        width: Math.max(1, Math.ceil(20 * s.pxScale))
                        height: Math.max(1, Math.ceil(20 * s.pxScale))
                        scale: 1 / s.pxScale
                        transformOrigin: Item.TopLeft
                        smooth: true
                        antialiasing: true
                        renderTarget: Canvas.Image
                        onWidthChanged: requestPaint()
                        onPaint: {
                            var ctx = getContext("2d");
                            ctx.reset();
                            ctx.clearRect(0, 0, width, height);
                            ctx.scale(s.pxScale, s.pxScale);

                            var cx = 10, cy = 10, r = 9.5;
                            ctx.save();
                            ctx.beginPath();
                            ctx.arc(cx, cy, r, 0, Math.PI * 2);
                            ctx.clip();

                            var steps = 90;
                            for (var k = 0; k < steps; k++) {
                                var a0 = (k / steps) * Math.PI * 2;
                                var a1 = ((k + 1.35) / steps) * Math.PI * 2;
                                var hue = (k / steps) * 360;
                                ctx.beginPath();
                                ctx.moveTo(cx, cy);
                                ctx.arc(cx, cy, r + 0.5, a0, a1);
                                ctx.closePath();
                                ctx.fillStyle = "hsl(" + Math.round(hue) + ", 90%, 54%)";
                                ctx.fill();
                            }

                            var sheen = ctx.createRadialGradient(cx, cy - 2, 0.5, cx, cy, r);
                            sheen.addColorStop(0.0, "rgba(255,255,255,0.22)");
                            sheen.addColorStop(0.65, "rgba(255,255,255,0.0)");
                            sheen.addColorStop(1.0, "rgba(0,0,0,0.14)");
                            ctx.fillStyle = sheen;
                            ctx.fillRect(0, 0, 20, 20);
                            ctx.restore();

                            ctx.beginPath();
                            ctx.arc(cx, cy, r, 0, Math.PI * 2);
                            ctx.lineWidth = 0.85;
                            ctx.strokeStyle = Theme.dark ? "rgba(255,255,255,0.18)" : "rgba(0,0,0,0.16)";
                            ctx.stroke();
                        }
                    }
                }

                Rectangle {
                    visible: s.ring && sw.sel
                    width: 26; height: 26; radius: 13
                    color: "transparent"
                    border.width: 2
                    border.color: Theme.accent
                }

                Rectangle {
                    visible: !s.ring
                    anchors.fill: parent
                    radius: width / 2
                    color: sw.isMulti ? "transparent" : sw.c
                    border.width: sw.sel ? 2 : 1
                    border.color: sw.sel ? Theme.colors.text : Theme.colors.cardBorder
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: s.enabled
                    cursorShape: Qt.PointingHandCursor
                    onClicked: s.choose(sw.c)
                }
            }
        }
    }

    Text {
        visible: s.showSelectedName && s.selectedIndex >= 0 && s.selectedName !== ""
        y: s.swatchSize + 3
        x: {
            var cx = s.selectedIndex * (s.swatchSize + row.spacing) + s.swatchSize / 2;
            return Math.min(row.width - width, cx - width / 2);
        }
        text: s.selectedName
        color: Theme.colors.text2
        font.family: Theme.fontFamily
        font.pixelSize: Theme.type.footnote
    }

    FocusRing {
        target: s
        margin: -3
        radius: Theme.control.radius
        lineWidth: 2
        ringOpacity: 0.8
    }
}
