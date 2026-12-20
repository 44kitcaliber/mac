import QtQuick
import UI
import Lerp.Core

// A small (164 x 164) Notification Center widget, drawn after WacOS's built-in Calendar and Clock
// widgets: Liquid Glass tile, the weekday in red over a large day number, or an analog clock face.
Item {
    id: root

    required property var host
    required property var barPal
    property string kind: "calendar"
    property real cornerR: 26
    readonly property bool dark: host.effDark
    property date now: new Date()

    Timer {
        interval: 1000
        repeat: true
        running: root.visible && root.kind === "clock"
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }
    Connections {
        target: root.host
        function onCurrentDateChanged() { if (root.kind !== "clock") root.now = new Date(); }
    }

    LGlass {
        anchors.fill: parent
        dark: root.host.effDark
        cornerR: root.cornerR
        tint: root.host.glassOpacity
    }
    MenuBorder {
        z: 2
        anchors.fill: parent
        cornerR: root.cornerR
        dark: root.host.effDark
        tint: root.host.menuBorderColor
        amount: 0.65
    }

    Item {
        z: 3
        anchors.fill: parent
        visible: root.kind === "calendar"

        Text {
            x: 16; y: 14
            width: parent.width - 28; height: 16
            verticalAlignment: Text.AlignVCenter
            text: Qt.locale().dayName(root.now.getDay(), Locale.LongFormat).toUpperCase()
            color: Qt.rgba(1, 0.23, 0.19, 1)
            font.family: root.host.fontForWeight(Font.Medium, root.barPal.fam)
            font.pixelSize: 12
            font.weight: Font.Medium
            elide: Text.ElideRight
        }
        Text {
            x: 14; y: 28
            width: parent.width - 26; height: 54
            verticalAlignment: Text.AlignVCenter
            text: String(root.now.getDate())
            color: root.dark ? Qt.rgba(1, 1, 1, 0.95) : Qt.rgba(0, 0, 0, 0.88)
            font.family: root.barPal.fam
            font.pixelSize: 46
            font.weight: Font.Light
        }
        Text {
            x: 16; y: parent.height - 36
            width: parent.width - 28; height: 18
            verticalAlignment: Text.AlignVCenter
            text: I18n.tr("No events today")
            color: root.dark ? Qt.rgba(1, 1, 1, 0.55) : Qt.rgba(0, 0, 0, 0.5)
            font.family: root.barPal.fam
            font.pixelSize: 12
            elide: Text.ElideRight
        }
    }

    Canvas {
        id: face
        z: 3
        anchors.fill: parent
        visible: root.kind === "clock"
        renderTarget: Canvas.FramebufferObject
        antialiasing: true
        readonly property real sec: root.now.getSeconds()
        onSecChanged: requestPaint()
        Connections {
            target: root
            function onDarkChanged() { face.requestPaint(); }
        }
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const cx = width / 2, cy = height / 2;
            const r = Math.min(width, height) / 2 - 12;
            const ink = root.dark ? "rgba(255,255,255,0.95)" : "rgba(0,0,0,0.9)";
            ctx.fillStyle = root.dark ? "rgb(18,18,20)" : "#ffffff";
            ctx.beginPath();
            ctx.arc(cx, cy, r, 0, Math.PI * 2);
            ctx.fill();
            ctx.fillStyle = ink;
            ctx.font = "500 " + Math.round(r * 0.22) + "px '" + root.barPal.fam + "'";
            ctx.textAlign = "center";
            ctx.textBaseline = "middle";
            for (let i = 1; i <= 12; i++) {
                const a = i * Math.PI / 6;
                ctx.fillText(String(i), cx + Math.sin(a) * r * 0.78, cy - Math.cos(a) * r * 0.78);
            }
            const d = root.now;
            const s = d.getSeconds();
            const mn = d.getMinutes() + s / 60;
            const hr = (d.getHours() % 12) + mn / 60;
            function hand(ang, len, w, col, tail) {
                const dx = Math.sin(ang), dy = -Math.cos(ang);
                ctx.strokeStyle = col;
                ctx.lineWidth = w;
                ctx.lineCap = "round";
                ctx.beginPath();
                ctx.moveTo(cx - dx * tail, cy - dy * tail);
                ctx.lineTo(cx + dx * len, cy + dy * len);
                ctx.stroke();
            }
            hand(hr * Math.PI / 6, r * 0.48, 3.2, ink, 0);
            hand(mn * Math.PI / 30, r * 0.72, 2.4, ink, 0);
            hand(s * Math.PI / 30, r * 0.80, 1.0, "rgb(255,148,0)", r * 0.15);
            ctx.fillStyle = "rgb(255,148,0)";
            ctx.beginPath();
            ctx.arc(cx, cy, 2.6, 0, Math.PI * 2);
            ctx.fill();
        }
    }
}
