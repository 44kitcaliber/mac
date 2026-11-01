.pragma library

function cmds(ox, oy, W, H, r, tx, tw, th, tr) {
    var c = Math.max(0.5, Math.min(r * 1.12, W / 2, H / 2));
    var ck = c * 0.66;
    var rx = ox + W;
    var by = oy + H;

    var out = [
        ["M", ox + c, oy],
        ["L", rx - c, oy],
        ["C", rx - c + ck, oy, rx, oy + c - ck, rx, oy + c],
        ["L", rx, by - c],
        ["C", rx, by - c + ck, rx - c + ck, by, rx - c, by]
    ];

    if (th > 0 && tw > 0) {
        var hb = Math.min(tw / 2, Math.max(0, (W - 2 * c) / 2));
        if (hb > 0) {
            var hw0 = hb * 0.68;
            var f = hb - hw0;
            var g = Math.max(tr, 0.5) * 1.5;

            // Solve for sharp apex depth so the quadratic tip midpoint lands at exact depth th.
            var thA = th;
            var L = 1;
            var uy = 1;
            for (var i = 0; i < 4; i++) {
                L = Math.hypot(hw0, thA);
                uy = thA / L;
                thA = th + 0.5 * g * uy;
            }
            L = Math.hypot(hw0, thA);
            var ux = hw0 / L;
            uy = thA / L;

            var cx = ox + Math.max(c + hb, Math.min(W - c - hb, tx));
            out.push(
                ["L", cx + hb, by],
                ["Q", cx + hw0, by, cx + hw0 - ux * f, by + uy * f],
                ["L", cx + ux * g, by + thA - uy * g],
                ["Q", cx, by + thA, cx - ux * g, by + thA - uy * g],
                ["L", cx - hw0 + ux * f, by + uy * f],
                ["Q", cx - hw0, by, cx - hb, by]
            );
        }
    }

    out.push(
        ["L", ox + c, by],
        ["C", ox + c - ck, by, ox, by - c + ck, ox, by - c],
        ["L", ox, oy + c],
        ["C", ox, oy + c - ck, ox + c - ck, oy, ox + c, oy],
        ["Z"]
    );
    return out;
}

function build(ctx, ox, oy, W, H, r, tx, tw, th, tr) {
    var list = cmds(ox, oy, W, H, r, tx, tw, th, tr);
    ctx.beginPath();
    for (var i = 0; i < list.length; i++) {
        var p = list[i];
        var op = p[0];
        if (op === "M") {
            ctx.moveTo(p[1], p[2]);
        } else if (op === "L") {
            ctx.lineTo(p[1], p[2]);
        } else if (op === "C") {
            ctx.bezierCurveTo(p[1], p[2], p[3], p[4], p[5], p[6]);
        } else if (op === "Q") {
            ctx.quadraticCurveTo(p[1], p[2], p[3], p[4]);
        } else if (op === "Z") {
            ctx.closePath();
        }
    }
}

function svg(ox, oy, W, H, r, tx, tw, th, tr) {
    var list = cmds(ox, oy, W, H, r, tx, tw, th, tr);
    var out = "";
    for (var i = 0; i < list.length; i++) {
        var p = list[i];
        out += p[0];
        for (var j = 1; j < p.length; j++) {
            out += (j > 1 ? " " : "") + p[j].toFixed(2);
        }
        out += " ";
    }
    return out;
}
