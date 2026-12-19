// Width-budget policy for left, centred, and right menu-bar groups.

var EDGE = 8;
var GAP = 8;

function num(v, fallback) {
    v = Number(v);
    return isFinite(v) ? v : fallback;
}

function fit(width, left, center, right, opts) {
    opts = opts || {};
    var edge = Math.max(0, num(opts.edge, EDGE));
    var gap = Math.max(0, num(opts.gap, GAP));
    var l = Math.max(0, num(left, 0));
    var c = Math.max(0, num(center, 0));
    var r = Math.max(0, num(right, 0));
    var space = Math.max(0, num(width, 0) - edge * 2);

    var out = {
        left: l,
        center: c,
        right: r,
        clip: { left: false, center: false, right: false }
    };

    // Reserve the wider side on both flanks so the centre stays screen-centred.
    var sideNeeds = Math.max(l, r);
    if (sideNeeds * 2 + gap * 2 + c <= space) return out;

    var sideSpace = Math.max(0, space - gap * 2);
    if (l + r > sideSpace) {
        // Proportional split; rounding remainder goes to the left title (elides better than icons).
        out.left = Math.min(l, Math.floor(sideSpace * (l / (l + r))));
        out.right = Math.min(r, sideSpace - out.left);
        var spare = sideSpace - out.left - out.right;
        if (spare > 0) out.left = Math.min(l, out.left + spare);
        out.center = 0;
        out.clip.left = out.left < l;
        out.clip.right = out.right < r;
        out.clip.center = c > 0;
        return out;
    }

    var centerBudget = Math.max(0, space - sideNeeds * 2 - gap * 2);
    out.center = Math.min(c, centerBudget);
    out.clip.center = out.center < c;
    return out;
}

function visibleMenuEntries(showSystem, showApp) {
    var out = [];
    if (showSystem) out.push({ id: "system", label: "" });
    if (showApp) out.push({ id: "app", label: "" });
    return out;
}

if (typeof module !== "undefined") {
    module.exports = { EDGE: EDGE, GAP: GAP, fit: fit, visibleMenuEntries: visibleMenuEntries };
}
