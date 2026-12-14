.pragma library

var ccDefault = [
    "wifi", "nowplaying", "bluetooth", "record", "airplane", "keepawake",
    "darkmode", "nightshift", "focus", "display", "sound"
];

var specs = [
    { id: "wifi",        label: "Wi-Fi",             glyph: "wifi",       w: 2, h: 1, sizes: [[2, 1], [1, 1]] },
    { id: "bluetooth",   label: "Bluetooth",         glyph: "bluetooth",  w: 2, h: 1, sizes: [[2, 1], [1, 1]] },
    { id: "airplane",    label: "Airplane Mode",     glyph: "airplane",   w: 1, h: 1 },
    { id: "focus",       label: "Do Not Disturb",    glyph: "moon",       w: 2, h: 1, sizes: [[2, 1], [1, 1]] },
    { id: "nightshift",  label: "Night Shift",       glyph: "nightshift", w: 1, h: 1 },
    { id: "keepawake",   label: "Keep Awake",        glyph: "coffee",     w: 1, h: 1 },
    { id: "darkmode",    label: "Dark Mode",         glyph: "contrast",   w: 1, h: 1 },
    { id: "gaming",      label: "Game Mode",         glyph: "gamepad",    w: 2, h: 1, sizes: [[2, 1], [1, 1]] },
    { id: "record",      label: "Record Screen",     glyph: "record",     w: 2, h: 1, sizes: [[2, 1], [1, 1]] },
    { id: "capture",     label: "Capture Screen",    glyph: "monitor",    w: 2, h: 1, sizes: [[2, 1], [1, 1]] },
    { id: "capture_sel", label: "Capture Selection", glyph: "photo",      w: 2, h: 1, sizes: [[2, 1], [1, 1]] },
    { id: "nowplaying",  label: "Now Playing",       glyph: "note",       w: 2, h: 2 },
    { id: "display",     label: "Display",           glyph: "sun",        w: 4, h: 1, sizes: [[4, 1], [2, 1]] },
    { id: "sound",       label: "Sound",             glyph: "speaker",    w: 4, h: 1, sizes: [[4, 1], [2, 1]] }
];

function catalog(tr) {
    var fn = tr || function (s) { return s; };
    return specs.map(function (item) {
        var row = { id: item.id, label: fn(item.label), glyph: item.glyph, w: item.w, h: item.h };
        if (item.sizes) row.sizes = item.sizes;
        return row;
    });
}

function entryId(entry) {
    var s = String(entry || "");
    var i = s.indexOf(":");
    return i >= 0 ? s.slice(0, i) : s;
}

function findDef(id, catalogList) {
    var clean = entryId(id);
    var list = catalogList || specs;
    for (var i = 0; i < list.length; i++) if (list[i].id === clean) return list[i];
    return null;
}

function parseEntry(entry, catalogList) {
    var s = String(entry || "");
    var i = s.indexOf(":");
    var d = findDef(i >= 0 ? s.slice(0, i) : s, catalogList);
    if (!d) return null;
    var w = d.w, h = d.h;
    if (i >= 0) {
        var m = /^(\d+)x(\d+)$/.exec(s.slice(i + 1));
        if (m) {
            w = Math.max(1, Math.min(4, parseInt(m[1], 10)));
            h = Math.max(1, Math.min(2, parseInt(m[2], 10)));
        }
    }
    return { id: d.id, w: w, h: h, def: d };
}

function layout(ids, cellH, gap, sliderGap) {
    var cols = 4, occ = [], out = [], seen = {}, rows = 0;
    function isFree(r, c, w, h) {
        for (var y = r; y < r + h; y++)
            for (var x = c; x < c + w; x++)
                if (occ[y] && occ[y][x]) return false;
        return true;
    }
    function mark(r, c, w, h) {
        for (var y = r; y < r + h; y++) {
            if (!occ[y]) occ[y] = [];
            for (var x = c; x < c + w; x++) occ[y][x] = true;
        }
    }
    var list = ids || [];
    for (var i = 0; i < list.length; i++) {
        var p = parseEntry(list[i]);
        if (!p || seen[p.id]) continue;
        seen[p.id] = true;
        var placed = false;
        for (var r = 0; !placed; r++) {
            for (var c = 0; c + p.w <= cols; c++) {
                if (isFree(r, c, p.w, p.h)) {
                    mark(r, c, p.w, p.h);
                    out.push({ id: p.id, col: c, row: r, w: p.w, h: p.h });
                    rows = Math.max(rows, r + p.h);
                    placed = true;
                    break;
                }
            }
        }
    }
    var sliderRow = [], ys = [];
    for (var k = 0; k < out.length; k++) {
        if (out[k].id === "display" || out[k].id === "sound")
            for (var rr = out[k].row; rr < out[k].row + out[k].h; rr++) sliderRow[rr] = true;
    }
    for (var r2 = 0; r2 < rows; r2++)
        ys[r2] = r2 === 0 ? 0 : ys[r2 - 1] + cellH + ((sliderRow[r2] || sliderRow[r2 - 1]) ? sliderGap : gap);
    for (var m = 0; m < out.length; m++) {
        out[m].y = ys[out[m].row];
        out[m].hpx = ys[out[m].row + out[m].h - 1] + cellH - ys[out[m].row];
    }
    return { items: out, rows: rows, total: rows > 0 ? ys[rows - 1] + cellH : 0 };
}

function indexOf(controls, id) {
    var clean = entryId(id);
    var list = controls || [];
    for (var i = 0; i < list.length; i++) if (entryId(list[i]) === clean) return i;
    return -1;
}

function add(controls, id) {
    var clean = entryId(id);
    var list = controls || [];
    return indexOf(list, clean) < 0 ? list.concat([clean]) : null;
}

function remove(controls, id) {
    var clean = entryId(id);
    return (controls || []).filter(function (x) { return entryId(x) !== clean; });
}

function resize(controls, id) {
    var clean = entryId(id);
    var idx = indexOf(controls, clean);
    var def = findDef(clean);
    if (idx < 0 || !def || !def.sizes || def.sizes.length < 2) return null;
    var cur = parseEntry(controls[idx]);
    var nextIdx = 0;
    for (var i = 0; i < def.sizes.length; i++) {
        if (def.sizes[i][0] === cur.w && def.sizes[i][1] === cur.h) {
            nextIdx = (i + 1) % def.sizes.length;
            break;
        }
    }
    var nw = def.sizes[nextIdx][0], nh = def.sizes[nextIdx][1];
    var order = controls.slice();
    order[idx] = (nw === def.w && nh === def.h) ? clean : (clean + ":" + nw + "x" + nh);
    return order;
}

function drop(controls, plan, gap, sliderGap, id, px, py, cw, ch, gridH) {
    var order = (controls || []).slice();
    var from = indexOf(order, id);
    if (from < 0) return null;
    var to = -1;
    if (typeof px === "string") {
        to = indexOf(order, px);
    } else {
        var best = 1e18, it = (plan && plan.items) ? plan.items : [];
        for (var i = 0; i < it.length; i++) {
            if (it[i].id === entryId(id)) continue;
            var o = it[i];
            var cx = o.col * (cw + gap) + (o.w * cw + (o.w - 1) * gap) / 2;
            var cy = o.y + o.hpx / 2;
            var dd = (cx - px) * (cx - px) + (cy - py) * (cy - py);
            if (dd < best) { best = dd; to = indexOf(order, o.id); }
        }
        if (py > gridH + sliderGap) to = order.length - 1;
    }
    if (to < 0 || to === from) return null;
    var moved = order.splice(from, 1)[0];
    order.splice(to, 0, moved);
    return order;
}
