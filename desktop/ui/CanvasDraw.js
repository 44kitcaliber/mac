.pragma library

var PI = Math.PI;

function rgba(r, g, b, a) {
    return "rgba(" + Math.round(r * 255) + "," + Math.round(g * 255) + "," + Math.round(b * 255) + "," + a + ")";
}

function mix(a, b, t) {
    return a + (b - a) * t;
}

function circ(ctx, x, y, r, fill) {
    ctx.beginPath();
    ctx.arc(x, y, r, 0, PI * 2);
    if (fill === true) ctx.fill();
    else if (fill === false) ctx.stroke();
}

function line(ctx, x1, y1, x2, y2) {
    ctx.beginPath();
    ctx.moveTo(x1, y1);
    ctx.lineTo(x2, y2);
    ctx.stroke();
}

function lines(ctx, segs) {
    for (var i = 0; i < segs.length; i += 4)
        line(ctx, segs[i], segs[i + 1], segs[i + 2], segs[i + 3]);
}

function poly(ctx, p, fill) {
    ctx.beginPath();
    ctx.moveTo(p[0], p[1]);
    for (var i = 2; i < p.length; i += 2)
        ctx.lineTo(p[i], p[i + 1]);
    if (fill) { ctx.closePath(); ctx.fill(); }
    else ctx.stroke();
}

function rpoly(ctx, p, r) {
    var n = p.length / 2;
    ctx.beginPath();
    ctx.moveTo((p[0] + p[2 * (n - 1)]) / 2, (p[1] + p[2 * (n - 1) + 1]) / 2);
    for (var q = 0; q < n; q++) {
        var x = p[2 * q], y = p[2 * q + 1];
        var nx = p[2 * ((q + 1) % n)], ny = p[2 * ((q + 1) % n) + 1];
        ctx.arcTo(x, y, (x + nx) / 2, (y + ny) / 2, r);
    }
    ctx.closePath();
    ctx.fill();
}

function roundRect(ctx, x, y, w, h, r, fill) {
    ctx.beginPath();
    ctx.moveTo(x + r, y);
    ctx.lineTo(x + w - r, y);
    ctx.arcTo(x + w, y, x + w, y + r, r);
    ctx.lineTo(x + w, y + h - r);
    ctx.arcTo(x + w, y + h, x + w - r, y + h, r);
    ctx.lineTo(x + r, y + h);
    ctx.arcTo(x, y + h, x, y + h - r, r);
    ctx.lineTo(x, y + r);
    ctx.arcTo(x, y, x + r, y, r);
    ctx.closePath();
    if (fill === true) ctx.fill();
    else if (fill === false) ctx.stroke();
}

function cut(ctx, fn) {
    ctx.globalCompositeOperation = "destination-out";
    fn();
    ctx.globalCompositeOperation = "source-over";
}

function rays(ctx, n, r1, r2) {
    for (var i = 0; i < n; i++) {
        var a = i * (2 * PI / n);
        line(ctx, 9 + Math.cos(a) * r1, 9 + Math.sin(a) * r1, 9 + Math.cos(a) * r2, 9 + Math.sin(a) * r2);
    }
}

// Help-search result icon on a 19x14 grid (scaled to fit): a menu frame with two text lines and a
// selected row (the bar, in accentColor) whose own text line is knocked out. Original artwork.
function drawMenuItemGlyph(ctx, w, h, color, accentColor) {
    var s = Math.min(w / 19, h / 14);
    ctx.save();
    ctx.translate((w - 19 * s) / 2, (h - 14 * s) / 2);
    ctx.scale(s, s);
    ctx.lineCap = "round";
    ctx.lineJoin = "round";
    ctx.strokeStyle = color;
    ctx.lineWidth = 1.1;
    roundRect(ctx, 1.5, 0.75, 16, 12.5, 2.6, false);
    ctx.lineWidth = 1.0;
    line(ctx, 4.5, 3.6, 11, 3.6);
    line(ctx, 4.5, 10.4, 9.5, 10.4);
    ctx.fillStyle = accentColor;
    roundRect(ctx, 3.2, 5.4, 12.6, 3.2, 1.6, true);
    cut(ctx, function () { ctx.lineWidth = 1.0; line(ctx, 4.9, 7.0, 9.2, 7.0); });
    ctx.restore();
}

// Draws glyphs shared by WGlyph and DesktopGlyph on an 18x18 grid. Returns true if handled.
function drawSharedGlyph(ctx, k, level, opts) {
    var o = opts || {};
    switch (k) {
    case "airplane":
    case "plane":
        line(ctx, 9, 1.8, 9, 16.2);
        poly(ctx, [2, 10.5, 9, 7, 16, 10.5], false);
        poly(ctx, [6, 15.5, 9, 13.5, 12, 15.5], false);
        return true;
    case "moon":
        circ(ctx, 9, 9, 6.6, true);
        cut(ctx, function () { circ(ctx, 12.1, 6.5, 5.4, true); });
        return true;
    case "sun":
        if (o.filledSun) {
            circ(ctx, 9, 9, 3.2, true);
            rays(ctx, 8, 5.0, 7.0);
        } else {
            var r = 2.2 + level * 0.5, a = r + 2.2, b = a + 1.2 + level * 0.4;
            circ(ctx, 9, 9, r, false);
            rays(ctx, 8, a, b);
        }
        return true;
    case "nightshift":
    case "sunrise":
        ctx.beginPath(); ctx.arc(9, 11, 4, PI, PI * 2); ctx.stroke();
        lines(ctx, [2, 11, 16, 11, 5.5, 14.5, 12.5, 14.5, 9, 3.2, 9, 5, 3.6, 5.6, 4.9, 6.9, 14.4, 5.6, 13.1, 6.9]);
        return true;
    case "headphones":
        ctx.beginPath(); ctx.arc(9, 9.8, 5.9, PI, 0, false); ctx.stroke();
        roundRect(ctx, 2.5, 9.4, 3.3, 5.8, 1.5, true);
        roundRect(ctx, 12.2, 9.4, 3.3, 5.8, 1.5, true);
        return true;
    case "camera":
        roundRect(ctx, 2, 4.6, 14, 9.6, 2.2, false);
        circ(ctx, 9, 9.4, 2.7, false);
        line(ctx, 6.8, 3, 11.2, 3);
        return true;
    case "note":
    case "music":
        lines(ctx, [7, 12.5, 7, 3.5, 7, 3.5, 14, 2.2, 14, 2.2, 14, 11]);
        circ(ctx, 5.2, 13, 2, true);
        circ(ctx, 12.2, 11.6, 2, true);
        return true;
    case "bolt":
        poly(ctx, [10, 1.5, 4.5, 10, 8.4, 10, 7.6, 16.5, 13.5, 7.6, 9.6, 7.6], true);
        return true;
    case "folder":
        ctx.beginPath();
        ctx.moveTo(2.2, 13); ctx.lineTo(2.2, 5.6);
        ctx.arcTo(2.2, 3.8, 4, 3.8, 1.8); ctx.lineTo(6.6, 3.8); ctx.lineTo(8.2, 5.8);
        ctx.lineTo(14, 5.8); ctx.arcTo(15.8, 5.8, 15.8, 7.6, 1.8); ctx.lineTo(15.8, 13);
        ctx.arcTo(15.8, 15.2, 13.6, 15.2, 2.2); ctx.lineTo(4.4, 15.2);
        ctx.arcTo(2.2, 15.2, 2.2, 13, 2.2); ctx.closePath(); ctx.stroke();
        return true;
    case "smile":
        circ(ctx, 9, 9, 6.6, false);
        circ(ctx, 6.7, 7.5, 0.95, true);
        circ(ctx, 11.3, 7.5, 0.95, true);
        ctx.beginPath(); ctx.arc(9, 9.2, 3.7, 0.25, PI - 0.25, false); ctx.stroke();
        return true;
    case "doc":
        ctx.beginPath(); ctx.moveTo(4.6, 2.2); ctx.lineTo(10.2, 2.2); ctx.lineTo(13.8, 5.8);
        ctx.lineTo(13.8, 15.8); ctx.lineTo(4.6, 15.8); ctx.closePath(); ctx.stroke();
        poly(ctx, [10.2, 2.2, 10.2, 5.8, 13.8, 5.8], false);
        lines(ctx, [6.8, 9.6, 11.6, 9.6, 6.8, 12.4, 11.6, 12.4]);
        return true;
    case "link":
        ctx.save(); ctx.translate(9, 9); ctx.rotate(-PI / 4);
        roundRect(ctx, -7.2, -2.7, 8.2, 5.4, 2.7, false);
        roundRect(ctx, -1, -2.7, 8.2, 5.4, 2.7, false);
        ctx.restore();
        return true;
    case "photo":
        roundRect(ctx, 2.4, 3.4, 13.2, 11.2, 2.2, false);
        circ(ctx, 6.4, 7.4, 1.3, true);
        poly(ctx, [3.2, 13.4, 7.6, 9.4, 10.4, 12, 12.4, 10.2, 14.8, 13.4], false);
        return true;
    case "lock":
        roundRect(ctx, 3.6, 8, 10.8, 7.8, 2, o.filledLock !== false);
        ctx.beginPath(); ctx.moveTo(6, 8); ctx.lineTo(6, 6);
        ctx.arc(9, 6, 3, PI, 0, false); ctx.lineTo(12, 8); ctx.stroke();
        return true;
    case "check":
        poly(ctx, [3.5, 9.5, 7.5, 13.5, 14.5, 4.5], false);
        return true;
    case "about":
    case "info":
        circ(ctx, 9, 9, o.infoRadius || 7.4, false);
        circ(ctx, 9, 5.6, 1.05, true);
        line(ctx, 9, 8.3, 9, 13);
        return true;
    case "sharebox":
        ctx.beginPath();
        ctx.moveTo(6.2, 6.6); ctx.lineTo(4.2, 6.6);
        ctx.quadraticCurveTo(3.2, 6.6, 3.2, 7.6);
        ctx.lineTo(3.2, 14.4);
        ctx.quadraticCurveTo(3.2, 15.4, 4.2, 15.4);
        ctx.lineTo(13.8, 15.4);
        ctx.quadraticCurveTo(14.8, 15.4, 14.8, 14.4);
        ctx.lineTo(14.8, 7.6);
        ctx.quadraticCurveTo(14.8, 6.6, 13.8, 6.6);
        ctx.lineTo(11.8, 6.6);
        ctx.stroke();
        line(ctx, 9, 10.8, 9, 2.6);
        poly(ctx, [6.2, 5.2, 9, 2.4, 11.8, 5.2], false);
        return true;
    default:
        return false;
    }
}
