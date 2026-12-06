import QtQuick
import "CanvasDraw.js" as CD

Canvas {
    id: gl
    property string kind: ""
    property color color: Theme.colors.text
    property real level: 3          // speaker/sun 0..3, wifi 0..3, battery 0..100
    property bool flag: false       // disabled slash for wifi/bluetooth/mic
    // Second colour for duotone kinds (menuitem: the selection bar).
    property color accentColor: color
    width: 18; height: 18
    antialiasing: true
    readonly property var knownKinds: [
        "arch", "wifi", "bluetooth", "airplane", "moon", "sun", "nightshift", "coffee", "speaker",
        "record", "stoprec", "mic", "headphones", "monitor", "camera", "ethernet", "keyboard", "mouse",
        "trackpad", "shuffle", "repeat", "play", "pause", "next", "prev", "note", "search",
        "cc", "volume", "bolt", "appstore", "folder", "layers", "clipboard", "smile", "doc", "link",
        "photo", "return", "dots", "lock", "power", "restart", "logout", "contrast", "check", "chevL",
        "chevR", "bell", "close", "gear",
        "globe", "vpn", "battery", "laptop", "update", "storage", "calendar", "list", "share", "reset",
        "accessibility", "about", "zoom", "motion", "speech", "pointer", "ear", "flower", "hand",
        "fingerprint", "users", "printer", "lockscreen", "shield", "gamepad", "phone",
        "appearance", "dock", "behavior", "menubar", "apps", "widgets", "wallpaper",
        "sharebox", "overlap", "glassClear", "glassTinted", "menuitem"
    ]
    function paintIfVisible() {
        if (visible && width > 0 && height > 0)
            requestPaint();
    }
    onKindChanged: { paintIfVisible(); noticeUnknownKind(); }
    function noticeUnknownKind() {
        if (kind !== "" && knownKinds.indexOf(kind) < 0) console.warn("WGlyph: unknown kind '" + kind + "'");
    }
    onColorChanged: paintIfVisible()
    onAccentColorChanged: paintIfVisible()
    onLevelChanged: paintIfVisible()
    onFlagChanged: paintIfVisible()
    onWidthChanged: paintIfVisible()
    onHeightChanged: paintIfVisible()
    onVisibleChanged: paintIfVisible()
    onPaint: {
        var ctx = getContext("2d");
        ctx.reset();
        if (kind === "menuitem") {
            CD.drawMenuItemGlyph(ctx, width, height, color, accentColor);
            return;
        }
        var s = Math.min(width, height) / 18;
        ctx.scale(s, s);
        ctx.strokeStyle = color;
        ctx.fillStyle = color;
        ctx.lineWidth = 1.5;
        ctx.lineCap = "round";
        ctx.lineJoin = "round";
        var PI = Math.PI;
        function gearPath(cx, cy, ro, ri, n) {
            var step = PI * 2 / n, hb = step * 0.3, ht = step * 0.2;
            ctx.beginPath();
            for (var t = 0; t < n; t++) {
                var a = t * step - PI / 2;
                if (t === 0) ctx.moveTo(cx + Math.cos(a - hb) * ri, cy + Math.sin(a - hb) * ri);
                ctx.lineTo(cx + Math.cos(a - ht) * ro, cy + Math.sin(a - ht) * ro);
                ctx.lineTo(cx + Math.cos(a + ht) * ro, cy + Math.sin(a + ht) * ro);
                ctx.lineTo(cx + Math.cos(a + hb) * ri, cy + Math.sin(a + hb) * ri);
                ctx.arc(cx, cy, ri, a + hb, a + step - hb, false);
            }
            ctx.closePath();
        }
        function head(x, y, dx, dy, len) {
            var l = Math.sqrt(dx * dx + dy * dy); dx /= l; dy /= l;
            var c = Math.cos(0.7), sn = Math.sin(0.7);
            ctx.beginPath();
            ctx.moveTo(x - len * (dx * c - dy * sn), y - len * (dy * c + dx * sn));
            ctx.lineTo(x, y);
            ctx.lineTo(x - len * (dx * c + dy * sn), y - len * (dy * c - dx * sn));
            ctx.stroke();
        }
        var k = kind, i2;

        if (k === "sharebox") ctx.lineWidth = 1.4;
        if (k === "about") ctx.lineWidth = 1.3;
        if (CD.drawSharedGlyph(ctx, k, level, { filledLock: true, infoRadius: 7.4 })) return;

        if (k === "arch") {
            ctx.translate(0.43, 0);
            ctx.beginPath();
            ctx.moveTo(8.54, 0.45);
            ctx.bezierCurveTo(7.78, 2.32, 7.32, 3.54, 6.48, 5.35);
            ctx.bezierCurveTo(7, 5.9, 7.63, 6.54, 8.67, 7.26);
            ctx.bezierCurveTo(7.56, 6.81, 6.8, 6.35, 6.23, 5.87);
            ctx.bezierCurveTo(5.15, 8.13, 3.45, 11.35, 0, 17.55);
            ctx.bezierCurveTo(2.71, 15.98, 4.81, 15.02, 6.77, 14.65);
            ctx.lineTo(6.64, 13.49);
            ctx.lineTo(6.64, 13.4);
            ctx.bezierCurveTo(6.68, 11.67, 7.59, 10.33, 8.66, 10.42);
            ctx.bezierCurveTo(9.72, 10.51, 10.56, 12, 10.51, 13.73);
            ctx.lineTo(10.4, 14.66);
            ctx.bezierCurveTo(12.34, 15.04, 14.44, 16, 17.13, 17.55);
            ctx.bezierCurveTo(16.6, 16.58, 16.12, 15.71, 15.67, 14.88);
            ctx.bezierCurveTo(14.96, 14.33, 14.22, 13.61, 12.75, 12.86);
            ctx.bezierCurveTo(13.77, 13.13, 14.51, 13.44, 15.08, 13.78);
            ctx.bezierCurveTo(10.24, 6.35, 9.4, 3.82, 8.54, 0.45);
            ctx.closePath();
            ctx.fill();
        } else if (k === "wifi") {
            var radii = [3.8, 7.2, 10.6];
            for (i2 = 0; i2 < 3; i2++) {
                ctx.globalAlpha = i2 >= level ? 0.3 : 1;
                ctx.beginPath(); ctx.arc(9, 14.6, radii[i2], -PI * 0.75, -PI * 0.25); ctx.stroke();
            }
            ctx.globalAlpha = 1;
            CD.circ(ctx, 9, 14.6, 1.3, true);
            if (flag) CD.line(ctx, 2.5, 2.5, 15.5, 15.5);
        } else if (k === "bluetooth") {
            CD.poly(ctx, [5, 5.5, 13, 12.5, 9, 16, 9, 2, 13, 5.5, 5, 12.5], false);
            if (flag) CD.line(ctx, 2.5, 2.5, 15.5, 15.5);
        } else if (k === "coffee") {
            ctx.beginPath(); ctx.moveTo(3.5, 7.5); ctx.lineTo(12, 7.5); ctx.lineTo(12, 11.5);
            ctx.quadraticCurveTo(12, 15, 7.75, 15); ctx.quadraticCurveTo(3.5, 15, 3.5, 11.5); ctx.closePath(); ctx.stroke();
            ctx.beginPath(); ctx.arc(12.4, 10, 2.2, -PI * 0.5, PI * 0.5); ctx.stroke();
            ctx.beginPath(); ctx.moveTo(6, 2.6); ctx.quadraticCurveTo(7.2, 4, 6, 5.4); ctx.stroke();
            ctx.beginPath(); ctx.moveTo(9.4, 2.6); ctx.quadraticCurveTo(10.6, 4, 9.4, 5.4); ctx.stroke();
        } else if (k === "speaker" || k === "volume") {
            var lv = k === "volume" ? 3 : level;
            CD.poly(ctx, [2.2, 7, 5.4, 7, 9.2, 3.6, 9.2, 14.4, 5.4, 11, 2.2, 11], true);
            if (lv <= 0) {
                CD.line(ctx, 12, 6.8, 16, 11.2); CD.line(ctx, 16, 6.8, 12, 11.2);
            } else {
                for (i2 = 1; i2 <= Math.min(2, Math.ceil(lv / 1.5)); i2++) {
                    ctx.beginPath(); ctx.arc(9.2, 9, 2.4 + i2 * 3.0, -0.62, 0.62); ctx.stroke();
                }
            }
        } else if (k === "record") {
            CD.circ(ctx, 9, 9, 7, false);
            CD.circ(ctx, 9, 9, 3.7, true);
        } else if (k === "stoprec") {
            CD.circ(ctx, 9, 9, 7, false);
            CD.roundRect(ctx, 5.9, 5.9, 6.2, 6.2, 1.6, true);
        } else if (k === "mic") {
            CD.roundRect(ctx, 6.5, 1.8, 5, 8.6, 2.5, false);
            ctx.beginPath(); ctx.arc(9, 8.4, 5, 0.12, PI - 0.12, false); ctx.stroke();
            CD.lines(ctx, [9, 13.4, 9, 16, 6.2, 16, 11.8, 16]);
            if (flag) CD.line(ctx, 2.5, 2.5, 15.5, 15.5);
        } else if (k === "monitor") {
            CD.roundRect(ctx, 2, 3, 14, 9.4, 1.8, false);
            CD.lines(ctx, [6.4, 15.4, 11.6, 15.4, 9, 12.4, 9, 15.4]);
        } else if (k === "ethernet") {
            CD.poly(ctx, [5.2, 4.6, 1.6, 9, 5.2, 13.4], false);
            CD.poly(ctx, [12.8, 4.6, 16.4, 9, 12.8, 13.4], false);
            CD.circ(ctx, 6.5, 9, 1.1, true);
            CD.circ(ctx, 9, 9, 1.1, true);
            CD.circ(ctx, 11.5, 9, 1.1, true);
        } else if (k === "keyboard") {
            CD.roundRect(ctx, 1, 4, 16, 10.4, 2, true);
            CD.cut(ctx, function () {
                for (var kr = 0; kr < 2; kr++)
                    for (var kx = 0; kx < 6; kx++) CD.roundRect(ctx, 2.7 + kx * 2.2, 5.7 + kr * 2.3, 1.5, 1.5, 0.4, true);
                CD.roundRect(ctx, 5, 10.6, 8, 1.6, 0.6, true);
            });
        } else if (k === "mouse") {
            CD.roundRect(ctx, 5, 2, 8, 14, 4, false);
            CD.line(ctx, 9, 3.5, 9, 7);
        } else if (k === "trackpad") {
            CD.roundRect(ctx, 1.6, 3.4, 14.8, 11.2, 2.4, true);
        } else if (k === "shuffle") {
            ctx.beginPath(); ctx.moveTo(2, 5.5); ctx.lineTo(5, 5.5); ctx.bezierCurveTo(8.5, 5.5, 9.5, 12.5, 13, 12.5); ctx.lineTo(15.5, 12.5); ctx.stroke();
            ctx.beginPath(); ctx.moveTo(2, 12.5); ctx.lineTo(5, 12.5); ctx.bezierCurveTo(8.5, 12.5, 9.5, 5.5, 13, 5.5); ctx.lineTo(15.5, 5.5); ctx.stroke();
            CD.poly(ctx, [13.6, 3.4, 16, 5.5, 13.6, 7.6], false);
            CD.poly(ctx, [13.6, 10.4, 16, 12.5, 13.6, 14.6], false);
        } else if (k === "repeat") {
            ctx.beginPath(); ctx.moveTo(3, 9); ctx.lineTo(3, 7.5); ctx.arcTo(3, 5, 5.5, 5, 2.5); ctx.lineTo(15, 5); ctx.stroke();
            CD.poly(ctx, [12.8, 2.9, 15, 5, 12.8, 7.1], false);
            ctx.beginPath(); ctx.moveTo(15, 9); ctx.lineTo(15, 10.5); ctx.arcTo(15, 13, 12.5, 13, 2.5); ctx.lineTo(3, 13); ctx.stroke();
            CD.poly(ctx, [5.2, 10.9, 3, 13, 5.2, 15.1], false);
        } else if (k === "play") {
            CD.rpoly(ctx, [5, 3.2, 15, 9, 5, 14.8], 0.8);
        } else if (k === "pause") {
            CD.roundRect(ctx, 4.2, 3.4, 3.4, 11.2, 0.7, true);
            CD.roundRect(ctx, 10.4, 3.4, 3.4, 11.2, 0.7, true);
        } else if (k === "next") {
            CD.rpoly(ctx, [1.8, 4, 8.6, 9, 1.8, 14], 0.6);
            CD.rpoly(ctx, [9.4, 4, 16.2, 9, 9.4, 14], 0.6);
        } else if (k === "prev") {
            CD.rpoly(ctx, [16.2, 4, 9.4, 9, 16.2, 14], 0.6);
            CD.rpoly(ctx, [8.6, 4, 1.8, 9, 8.6, 14], 0.6);
        } else if (k === "search") {
            CD.circ(ctx, 7.6, 7.6, 4.8, false);
            CD.line(ctx, 11.2, 11.2, 15.4, 15.4);
        } else if (k === "cc") {
            CD.roundRect(ctx, 2, 3, 14, 5.2, 2.6, false);
            CD.circ(ctx, 12.4, 5.6, 1.5, true);
            CD.roundRect(ctx, 2, 9.8, 14, 5.2, 2.6, false);
            CD.circ(ctx, 5.6, 12.4, 1.5, true);
        } else if (k === "appstore") {
            ctx.lineWidth = 2.3;
            CD.line(ctx, 10.0, 2.56, 5.5, 11.56);
            ctx.lineWidth = 1.9;
            CD.line(ctx, 1.74, 11.56, 15.78, 11.56);
            ctx.lineWidth = 1.7;
            CD.line(ctx, 4.0, 13.47, 3.07, 15.34);
            ctx.save();
            ctx.beginPath(); ctx.rect(0, 5.6, 18, 13); ctx.clip();
            ctx.globalCompositeOperation = "destination-out";
            ctx.lineWidth = 2.3;
            CD.line(ctx, 6.9, 2.56, 13.02, 15.34);
            ctx.restore();
            ctx.lineWidth = 2.3;
            CD.line(ctx, 7.5, 2.56, 13.62, 15.34);
        } else if (k === "layers") {
            ctx.beginPath(); ctx.moveTo(9, 2.4); ctx.lineTo(15.6, 5.8); ctx.lineTo(9, 9.2); ctx.lineTo(2.4, 5.8); ctx.closePath(); ctx.stroke();
            CD.poly(ctx, [2.4, 9.2, 9, 12.6, 15.6, 9.2], false);
            CD.poly(ctx, [2.4, 12.4, 9, 15.8, 15.6, 12.4], false);
        } else if (k === "clipboard") {
            CD.roundRect(ctx, 3.6, 3.4, 10.8, 12.6, 2, false);
            CD.roundRect(ctx, 6.4, 1.9, 5.2, 3.4, 1.2, false);
            CD.lines(ctx, [6.4, 9, 11.6, 9, 6.4, 12, 10, 12]);
        } else if (k === "return") {
            CD.poly(ctx, [14.5, 4, 14.5, 10, 4.5, 10], false);
            CD.poly(ctx, [7.5, 7, 4.5, 10, 7.5, 13], false);
        } else if (k === "dots") {
            CD.circ(ctx, 3.6, 9, 1.35, true);
            CD.circ(ctx, 9, 9, 1.35, true);
            CD.circ(ctx, 14.4, 9, 1.35, true);
        } else if (k === "power") {
            ctx.beginPath(); ctx.arc(9, 9.6, 6, -PI / 2 + 0.65, -PI / 2 - 0.65 + PI * 2, false); ctx.stroke();
            CD.line(ctx, 9, 2.2, 9, 8.4);
        } else if (k === "restart") {
            ctx.beginPath(); ctx.arc(9, 9, 5.8, -1.0, 4.4, false); ctx.stroke();
            CD.poly(ctx, [9.7, 2.7, 6.6, 1.6, 7.8, 5.4], true);
        } else if (k === "logout") {
            CD.poly(ctx, [9, 3, 3.5, 3, 3.5, 15, 9, 15], false);
            CD.line(ctx, 7.5, 9, 15.5, 9);
            CD.poly(ctx, [12.5, 6, 15.5, 9, 12.5, 12], false);
        } else if (k === "contrast") {
            CD.circ(ctx, 9, 9, 6.5, false);
            ctx.beginPath(); ctx.arc(9, 9, 6.5, -PI / 2, PI / 2, false); ctx.closePath(); ctx.fill();
        } else if (k === "chevL") {
            CD.poly(ctx, [11, 3.5, 5.5, 9, 11, 14.5], false);
        } else if (k === "chevR") {
            CD.poly(ctx, [7, 3.5, 12.5, 9, 7, 14.5], false);
        } else if (k === "bell") {
            ctx.beginPath(); ctx.moveTo(3.4, 12.9);
            ctx.bezierCurveTo(4.6, 11.8, 5.0, 10.6, 5.0, 8.2);
            ctx.bezierCurveTo(5.0, 5.6, 6.8, 3.9, 9.0, 3.9);
            ctx.bezierCurveTo(11.2, 3.9, 13.0, 5.6, 13.0, 8.2);
            ctx.bezierCurveTo(13.0, 10.6, 13.4, 11.8, 14.6, 12.9);
            ctx.closePath(); ctx.stroke();
            CD.line(ctx, 9, 2.2, 9, 3.9);
            ctx.beginPath(); ctx.arc(9, 14.3, 1.7, 0.25, PI - 0.25); ctx.stroke();
        } else if (k === "close") {
            CD.lines(ctx, [5, 5, 13, 13, 13, 5, 5, 13]);
        } else if (k === "gear") {
            ctx.lineWidth = 1.3;
            gearPath(9, 9, 8, 6.5, 10); ctx.stroke();
            CD.circ(ctx, 9, 9, 4.3, false);
            for (i2 = 0; i2 < 3; i2++) {
                var sp = -PI / 2 + i2 * PI * 2 / 3;
                CD.line(ctx, 9, 9, 9 + Math.cos(sp) * 4.3, 9 + Math.sin(sp) * 4.3);
            }
            CD.circ(ctx, 9, 9, 1.2, true);
        } else if (k === "globe") {
            ctx.lineWidth = 1.3;
            CD.circ(ctx, 9, 9, 7.4, false);
            ctx.beginPath(); ctx.ellipse(5.7, 1.6, 6.6, 14.8); ctx.stroke();
            CD.lines(ctx, [9, 1.6, 9, 16.4, 1.6, 9, 16.4, 9, 3, 5, 15, 5, 3, 13, 15, 13]);
        } else if (k === "vpn") {
            ctx.lineWidth = 1.25;
            CD.circ(ctx, 9, 7, 5.9, false);
            ctx.beginPath(); ctx.ellipse(6.4, 1.1, 5.2, 11.8); ctx.stroke();
            CD.lines(ctx, [9, 1.1, 9, 12.9, 3.1, 7, 14.9, 7, 4.1, 3.9, 13.9, 3.9, 4.1, 10.1, 13.9, 10.1]);
            ctx.lineWidth = 1.5;
            CD.lines(ctx, [9, 12.9, 9, 15.6, 2.6, 15.6, 15.4, 15.6]);
            CD.circ(ctx, 9, 15.6, 1.4, true);
        } else if (k === "battery") {
            var bf = Math.max(0, Math.min(1, level / 100));
            ctx.lineWidth = 1.3;
            CD.roundRect(ctx, 1, 4.8, 14.4, 8.4, 2.6, false);
            CD.roundRect(ctx, 16, 7.4, 1.4, 3.2, 0.7, true);
            if (bf > 0) CD.roundRect(ctx, 2.8, 6.6, Math.max(1.6, 10.8 * bf), 4.8, 1.3, true);
        } else if (k === "laptop") {
            ctx.lineWidth = 1.4;
            CD.roundRect(ctx, 3.2, 3.6, 11.6, 8.2, 1.4, false);
            CD.roundRect(ctx, 1, 12.8, 16, 2, 1, true);
        } else if (k === "update") {
            ctx.lineWidth = 1.2;
            gearPath(9, 9, 4.9, 3.8, 8); ctx.stroke();
            CD.circ(ctx, 9, 9, 1.5, false);
            ctx.lineWidth = 1.4;
            ctx.beginPath(); ctx.arc(9, 9, 7.6, -PI * 0.28, PI * 1.38, false); ctx.stroke();
            var ua = PI * 1.38;
            head(9 + Math.cos(ua) * 7.6, 9 + Math.sin(ua) * 7.6, -Math.sin(ua), Math.cos(ua), 2.6);
        } else if (k === "storage") {
            ctx.beginPath(); ctx.moveTo(1.6, 9.4); ctx.lineTo(4.4, 3.6); ctx.arcTo(4.8, 2.9, 5.6, 2.9, 0.8);
            ctx.lineTo(12.4, 2.9); ctx.arcTo(13.2, 2.9, 13.6, 3.6, 0.8); ctx.lineTo(16.4, 9.4); ctx.closePath(); ctx.fill();
            CD.roundRect(ctx, 1.6, 10.4, 14.8, 5.4, 1.6, true);
            CD.cut(ctx, function () { CD.circ(ctx, 12.6, 13.1, 0.9, true); CD.circ(ctx, 14.4, 13.1, 0.9, true); });
        } else if (k === "calendar") {
            ctx.lineWidth = 1.3;
            CD.roundRect(ctx, 1.4, 2.6, 13.6, 12.4, 2.2, false);
            ctx.save(); CD.roundRect(ctx, 1.4, 2.6, 13.6, 12.4, 2.2); ctx.clip(); ctx.fillRect(1.4, 2.6, 13.6, 3.2); ctx.restore();
            var cdots = [[4.4, 8.4], [7.3, 8.4], [10.2, 8.4], [4.4, 11.4], [7.3, 11.4]];
            for (i2 = 0; i2 < cdots.length; i2++) CD.circ(ctx, cdots[i2][0], cdots[i2][1], 0.8, true);
            CD.cut(ctx, function () { CD.circ(ctx, 13.4, 13.4, 4.7, true); });
            CD.circ(ctx, 13.4, 13.4, 3.6, true);
            ctx.lineWidth = 1.1;
            CD.cut(ctx, function () { CD.lines(ctx, [13.4, 13.4, 13.4, 11.3, 13.4, 13.4, 14.9, 13.4]); });
        } else if (k === "list") {
            for (i2 = 0; i2 < 3; i2++) {
                CD.circ(ctx, 3.2, 4.4 + i2 * 4.6, 1.1, true);
                CD.line(ctx, 6.6, 4.4 + i2 * 4.6, 15.6, 4.4 + i2 * 4.6);
            }
        } else if (k === "share") {
            ctx.save(); ctx.translate(9, 9); ctx.rotate(PI / 4);
            CD.roundRect(ctx, -5.9, -5.9, 11.8, 11.8, 2.4, true);
            ctx.restore();
            ctx.lineWidth = 1.3;
            CD.cut(ctx, function () {
                CD.circ(ctx, 9.6, 4.9, 1.2, true);
                CD.line(ctx, 9.2, 7.2, 8.4, 10.6);
                CD.poly(ctx, [6.8, 9.4, 8.9, 7.6, 11.2, 9.2], false);
                CD.poly(ctx, [6.8, 13.4, 8.4, 10.6, 10.6, 13.2], false);
            });
        } else if (k === "reset") {
            ctx.beginPath(); ctx.arc(9, 9.6, 6.4, -PI / 2, PI * 1.1, false); ctx.stroke();
            head(8.4, 3.2, -1, 0, 2.6);
        } else if (k === "accessibility") {
            ctx.lineWidth = 1.3;
            CD.circ(ctx, 9, 9, 7.4, false);
            CD.circ(ctx, 9, 4.9, 1.25, true);
            CD.poly(ctx, [5, 7.1, 9, 7.8, 13, 7.1], false);
            CD.line(ctx, 9, 7.8, 9, 10.6);
            CD.poly(ctx, [6.7, 13.9, 9, 10.6, 11.3, 13.9], false);
        } else if (k === "zoom") {
            CD.circ(ctx, 7.6, 7.6, 5.6, false);
            ctx.lineWidth = 2; CD.line(ctx, 11.8, 11.8, 15.8, 15.8);
            ctx.lineWidth = 1.3; CD.lines(ctx, [5, 7.6, 10.2, 7.6, 7.6, 5, 7.6, 10.2]);
        } else if (k === "motion") {
            CD.circ(ctx, 10.6, 9, 5.2, false);
            ctx.lineWidth = 1.3;
            ctx.beginPath(); ctx.arc(10.6, 9, 7.6, PI * 0.78, PI * 1.22, false); ctx.stroke();
            ctx.beginPath(); ctx.arc(10.6, 9, 7.6, PI * 0.36, PI * 0.6, false); ctx.stroke();
            ctx.beginPath(); ctx.arc(10.6, 9, 7.6, PI * 1.4, PI * 1.64, false); ctx.stroke();
            CD.circ(ctx, 10.6, 9, 2, true);
        } else if (k === "speech") {
            CD.roundRect(ctx, 1.4, 2.2, 15.2, 10.8, 3, true);
            CD.poly(ctx, [3.8, 12, 3.6, 16, 8, 12], true);
            ctx.lineWidth = 1.4;
            CD.cut(ctx, function () { CD.lines(ctx, [5.4, 6.6, 5.4, 8.6, 7.8, 5.2, 7.8, 10, 10.2, 6, 10.2, 9.2, 12.6, 6.8, 12.6, 8.4]); });
        } else if (k === "pointer") {
            CD.rpoly(ctx, [5, 1.8, 5, 15, 8.2, 12, 10.5, 16.6, 12.6, 15.6, 10.4, 11.1, 14.6, 11.1], 0.7);
        } else if (k === "ear") {
            ctx.beginPath(); ctx.moveTo(4.9, 9.2); ctx.lineTo(4.9, 7.6); ctx.arc(9.5, 7.6, 4.6, PI, PI * 2.12, false);
            ctx.bezierCurveTo(13.2, 11.8, 10.8, 12.2, 10.6, 14.2);
            ctx.quadraticCurveTo(10.2, 16.4, 7.4, 16); ctx.stroke();
            ctx.lineWidth = 1.3;
            ctx.beginPath(); ctx.arc(9.5, 7.8, 2.2, PI * 1.05, PI * 1.95, false);
            ctx.quadraticCurveTo(11.8, 9.6, 9.8, 10.8); ctx.quadraticCurveTo(8.4, 11.4, 8.2, 10); ctx.stroke();
        } else if (k === "flower") {
            ctx.lineWidth = 1.15;
            for (i2 = 0; i2 < 6; i2++) {
                var fa = i2 * PI / 3 - PI / 2;
                CD.circ(ctx, 9 + Math.cos(fa) * 3.9, 9 + Math.sin(fa) * 3.9, 3.6, false);
            }
        } else if (k === "hand") {
            var fx = [4.4, 7, 9.6, 12.2], ft = [4, 2, 2.6, 4.6];
            for (i2 = 0; i2 < 4; i2++) CD.roundRect(ctx, fx[i2], ft[i2], 2.1, 10 - ft[i2], 1.05, true);
            ctx.beginPath(); ctx.moveTo(4.4, 8.6); ctx.lineTo(14.3, 8.6); ctx.lineTo(14.3, 11.6);
            ctx.bezierCurveTo(14.3, 14.6, 12.6, 16.4, 9.6, 16.4); ctx.bezierCurveTo(7, 16.4, 5.6, 15.4, 4.4, 13.4);
            ctx.closePath(); ctx.fill();
            ctx.lineWidth = 2.1; CD.line(ctx, 5, 13.4, 2.3, 9.2);
        } else if (k === "fingerprint") {
            ctx.lineWidth = 1.15;
            ctx.beginPath(); ctx.arc(9, 9.6, 7.2, PI * 1.12, PI * 1.88, false); ctx.stroke();
            ctx.beginPath(); ctx.arc(9, 9.6, 5.4, PI * 0.95, PI * 2.12, false); ctx.stroke();
            ctx.beginPath(); ctx.arc(9, 9.6, 3.6, PI * 0.82, PI * 2.05, false); ctx.lineTo(12.2, 14.8); ctx.stroke();
            ctx.beginPath(); ctx.arc(9, 9.6, 1.8, PI, PI * 2, false); ctx.lineTo(10.6, 15.6); ctx.stroke();
            ctx.beginPath(); ctx.moveTo(7.2, 9.6); ctx.lineTo(7.4, 12.4); ctx.quadraticCurveTo(7.8, 15, 9, 16.4); ctx.stroke();
            ctx.beginPath(); ctx.moveTo(3.8, 13); ctx.quadraticCurveTo(4.8, 15.4, 6.6, 16.6); ctx.stroke();
        } else if (k === "users") {
            CD.circ(ctx, 12.6, 5.4, 2.4, true);
            ctx.beginPath(); ctx.moveTo(8.2, 13.2); ctx.quadraticCurveTo(8.4, 8.8, 12.6, 8.8); ctx.quadraticCurveTo(17, 8.8, 17, 13.2); ctx.closePath(); ctx.fill();
            CD.cut(ctx, function () {
                CD.circ(ctx, 6.6, 6.4, 3.8, true);
                ctx.beginPath(); ctx.moveTo(-0.6, 16.6); ctx.quadraticCurveTo(-0.4, 9.2, 6.6, 9.2); ctx.quadraticCurveTo(13.8, 9.2, 13.8, 16.6); ctx.closePath(); ctx.fill();
            });
            CD.circ(ctx, 6.6, 6.4, 2.7, true);
            ctx.beginPath(); ctx.moveTo(1, 15.4); ctx.quadraticCurveTo(1.2, 10.4, 6.6, 10.4); ctx.quadraticCurveTo(12.2, 10.4, 12.2, 15.4); ctx.closePath(); ctx.fill();
        } else if (k === "printer") {
            ctx.lineWidth = 1.3;
            CD.roundRect(ctx, 4.8, 1.8, 8.4, 4.6, 0.9, false);
            CD.roundRect(ctx, 1.4, 6, 15.2, 7.6, 2, true);
            CD.cut(ctx, function () { CD.roundRect(ctx, 3.8, 10, 10.4, 7.6, 1.2, true); CD.circ(ctx, 13.8, 8.2, 0.8, true); });
            CD.roundRect(ctx, 4.8, 10.9, 8.4, 5.4, 0.9, false);
            CD.line(ctx, 6.8, 13, 11.2, 13);
        } else if (k === "lockscreen") {
            CD.roundRect(ctx, 4.4, 6.6, 9.2, 6.6, 1.6, true);
            ctx.lineWidth = 1.4;
            ctx.beginPath(); ctx.moveTo(6.4, 6.8); ctx.lineTo(6.4, 4.8); ctx.arc(9, 4.8, 2.6, PI, 0, false); ctx.lineTo(11.6, 6.8); ctx.stroke();
            for (i2 = 0; i2 < 4; i2++) CD.circ(ctx, 4.2 + i2 * 3.2, 15.6, 0.95, true);
        } else if (k === "shield") {
            ctx.beginPath(); ctx.moveTo(9, 1.6);
            ctx.bezierCurveTo(11, 3, 13.4, 3.6, 15.4, 3.8); ctx.lineTo(15.4, 8.4);
            ctx.bezierCurveTo(15.4, 12.4, 12.8, 15, 9, 16.6);
            ctx.bezierCurveTo(5.2, 15, 2.6, 12.4, 2.6, 8.4); ctx.lineTo(2.6, 3.8);
            ctx.bezierCurveTo(4.6, 3.6, 7, 3, 9, 1.6); ctx.closePath(); ctx.fill();
        } else if (k === "gamepad") {
            ctx.beginPath(); ctx.moveTo(5.2, 4.8); ctx.lineTo(12.8, 4.8);
            ctx.bezierCurveTo(15.6, 4.8, 16.8, 7.4, 17.2, 11); ctx.bezierCurveTo(17.6, 14.4, 15.2, 15.4, 13.6, 13.4);
            ctx.lineTo(12.4, 12); ctx.lineTo(5.6, 12); ctx.lineTo(4.4, 13.4);
            ctx.bezierCurveTo(2.8, 15.4, 0.4, 14.4, 0.8, 11); ctx.bezierCurveTo(1.2, 7.4, 2.4, 4.8, 5.2, 4.8);
            ctx.closePath(); ctx.fill();
            ctx.lineWidth = 1.3;
            CD.cut(ctx, function () {
                CD.lines(ctx, [3.6, 8.4, 6.8, 8.4, 5.2, 6.8, 5.2, 10]);
                CD.circ(ctx, 12.4, 7.4, 0.9, true); CD.circ(ctx, 14.2, 9.2, 0.9, true);
            });
        } else if (k === "phone") {
            CD.roundRect(ctx, 4.8, 1.4, 8.4, 15.2, 2.2, false);
            CD.line(ctx, 7.8, 3.6, 10.2, 3.6);
        } else if (k === "appearance") {
            CD.circ(ctx, 9, 9, 7.2, false);
            ctx.beginPath(); ctx.arc(9, 9, 4.8, -PI / 2, PI / 2, false); ctx.closePath(); ctx.fill();
        } else if (k === "dock") {
            CD.roundRect(ctx, 1.4, 3, 15.2, 12, 2.4, false);
            CD.roundRect(ctx, 3.6, 10.2, 10.8, 2.8, 1.1, true);
        } else if (k === "behavior") {
            CD.roundRect(ctx, 1.4, 2, 15.2, 6.2, 3.1, true);
            CD.roundRect(ctx, 1.4, 9.8, 15.2, 6.2, 3.1, true);
            CD.cut(ctx, function () { CD.circ(ctx, 13.4, 5.1, 2.1, true); CD.circ(ctx, 4.6, 12.9, 2.1, true); });
        } else if (k === "menubar") {
            CD.roundRect(ctx, 1.4, 2.4, 15.2, 4.4, 1.4, true);
            CD.cut(ctx, function () { CD.roundRect(ctx, 3, 3.9, 4, 1.4, 0.7, true); });
            ctx.lineWidth = 1.3; CD.roundRect(ctx, 1.4, 8.6, 15.2, 7, 1.8, false);
        } else if (k === "apps" || k === "widgets") {
            var tq = [[1.8, 1.8], [10, 1.8], [1.8, 10], [10, 10]];
            for (i2 = 0; i2 < 4; i2++) {
                if (k === "widgets" && i2 === 3) {
                    ctx.lineWidth = 1.3;
                    CD.roundRect(ctx, tq[i2][0] + 0.65, tq[i2][1] + 0.65, 4.9, 4.9, 1.4, false);
                    ctx.lineWidth = 1.5;
                } else {
                    CD.roundRect(ctx, tq[i2][0], tq[i2][1], 6.2, 6.2, 1.8, true);
                }
            }
        } else if (k === "wallpaper") {
            ctx.lineWidth = 1.3;
            CD.roundRect(ctx, 1.4, 3, 15.2, 12, 2.2, false);
            CD.circ(ctx, 11.8, 6.8, 1.5, true);
            CD.poly(ctx, [3, 13.4, 7, 8.4, 10.2, 12, 12, 10.2, 15, 13.4], true);
        } else if (k === "overlap") {
            ctx.lineWidth = 1.4;
            ctx.beginPath();
            ctx.moveTo(5.6, 12.2); ctx.lineTo(3.4, 12.2);
            ctx.quadraticCurveTo(2.4, 12.2, 2.4, 11.2);
            ctx.lineTo(2.4, 3.8);
            ctx.quadraticCurveTo(2.4, 2.8, 3.4, 2.8);
            ctx.lineTo(10.8, 2.8);
            ctx.quadraticCurveTo(11.8, 2.8, 11.8, 3.8);
            ctx.lineTo(11.8, 5.8);
            ctx.stroke();
            CD.roundRect(ctx, 6.2, 6.2, 9.4, 9.4, 1.8, false);
        } else if (k === "glassClear") {
            ctx.lineWidth = 1.25;
            CD.roundRect(ctx, 1.6, 3.4, 10.8, 7.4, 2.4, false);
            CD.roundRect(ctx, 5.6, 7.2, 10.8, 7.4, 2.4, false);
        } else if (k === "glassTinted") {
            ctx.save();
            ctx.globalAlpha = 0.55;
            CD.roundRect(ctx, 1.6, 3.4, 10.8, 7.4, 2.4, true);
            ctx.restore();
            CD.roundRect(ctx, 5.6, 7.2, 10.8, 7.4, 2.4, true);
            ctx.save();
            ctx.lineWidth = 1.0;
            ctx.globalAlpha = 0.45;
            CD.roundRect(ctx, 5.6, 7.2, 10.8, 7.4, 2.4, false);
            ctx.restore();
        }
    }
}
