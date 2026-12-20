// Minimize target rectangles for zwlr_foreign_toplevel set_rectangle.

function valid(r) { return !!r && r.width > 0 && r.height > 0 && isFinite(r.x) && isFinite(r.y); }

function same(a, b) {
    return !!a && !!b && Math.round(a.x) === Math.round(b.x) && Math.round(a.y) === Math.round(b.y)
        && Math.round(a.width) === Math.round(b.width) && Math.round(a.height) === Math.round(b.height);
}

function findTl(list, tl) {
    for (var i = 0; i < list.length; i++) if (list[i].tl === tl) return i;
    return -1;
}

// Diff desired icon rects (later entries win) against prev -> { set, clear, want }.
function plan(entries, owns, prev) {
    var want = [];
    for (var i = 0; i < entries.length; i++) {
        var e = entries[i];
        if (!e || !valid(e.rect)) continue;
        for (var j = 0; j < e.tls.length; j++) {
            var tl = e.tls[j];
            if (!tl || (owns && !owns(tl))) continue;
            var at = findTl(want, tl);
            var o = { tl: tl, rect: { x: e.rect.x, y: e.rect.y, width: e.rect.width, height: e.rect.height } };
            if (at >= 0) want[at] = o; else want.push(o);
        }
    }
    var set = [], clear = [];
    prev = prev || [];
    for (var a = 0; a < want.length; a++) {
        var oldIdx = findTl(prev, want[a].tl);
        if (oldIdx < 0 || !same(prev[oldIdx].rect, want[a].rect)) set.push(want[a]);
    }
    for (var c = 0; c < prev.length; c++) {
        if (findTl(want, prev[c].tl) < 0) clear.push(prev[c].tl);
    }
    return { set: set, clear: clear, want: want };
}

// Single pinned dock (or the only active screen while a new window's monitor syncs) claims windows.
function owns(mine, winMon, singleDockMonitor, onlyScreen) {
    if (winMon === mine) return true;
    if (!!singleDockMonitor && mine === singleDockMonitor) return true;
    if (onlyScreen && !winMon) return true;
    return false;
}

// Window-space icon rect with the tuck slide cancelled out.
function revealed(local, dockWin, dockY, revealedY) {
    return {
        x: dockWin.x + local.x,
        y: dockWin.y - dockY + revealedY + local.y,
        width: local.width,
        height: local.height
    };
}

// Analytical surface-local rects for every non-leaving item in `items`.
// Immune to appear/leave animations, pinGap, drag dx, and tuck slide; optionally
// applies settled hover magnification when `layout.hover` ({ mx, effMag, magRadius }) is set.
function restRects(items, layout) {
    if (!Array.isArray(items) || !layout) return [];
    var surfW = layout.surfaceWidth || 0;
    var surfH = layout.surfaceHeight || 0;
    var iconSize = layout.iconSize || 0;
    if (surfW <= 0 || surfH <= 0 || iconSize <= 0) return [];

    var spacing = layout.spacing || 0;
    var sepWidth = layout.sepWidth || 0;
    var hPad = layout.hPad || 0;
    var topPad = layout.topPad || 0;
    var bottomPad = layout.bottomPad || 0;
    var margin = layout.margin || 0;
    var pluginsRoom = layout.pluginsRoom || 0;
    var bgHeight = iconSize + topPad + bottomPad;

    var live = [], appCount = 0, sepCount = 0;
    for (var i = 0; i < items.length; i++) {
        var it = items[i];
        if (!it || it.leaving) continue;
        live.push({ item: it, isSep: it.kind === "sep", nA: appCount, nS: sepCount });
        if (it.kind === "sep") sepCount++;
        else appCount++;
    }
    var totalCount = live.length;
    if (totalCount === 0) return [];

    var restRowW = Math.max(0, appCount * iconSize + sepCount * sepWidth + (totalCount - 1) * spacing);
    var hover = layout.hover;
    var useHover = !!hover && isFinite(hover.mx) && hover.effMag > 1 && hover.magRadius > 0;
    var refLeft = (surfW - restRowW - pluginsRoom) / 2;

    var widths = [], rowW = 0;
    for (var k = 0; k < live.length; k++) {
        var entry = live[k];
        var w = entry.isSep ? sepWidth : iconSize;
        if (useHover && !entry.isSep) {
            var c0 = entry.nA * (iconSize + spacing) + entry.nS * (sepWidth + spacing) + iconSize / 2;
            var dist = Math.abs(hover.mx - refLeft - c0);
            var f = dist < hover.magRadius ? 0.5 * (1 + Math.cos(Math.PI * dist / hover.magRadius)) : 0;
            w = iconSize * (1 + (hover.effMag - 1) * f);
        }
        widths.push(w);
        rowW += w;
    }
    rowW = Math.max(0, rowW + (totalCount - 1) * spacing);

    var dockW = rowW + hPad * 2 + pluginsRoom;
    var dockX = (surfW - dockW) / 2;
    var revealedY = surfH - margin - bgHeight;
    var dockWin = { x: dockX, y: revealedY };

    var out = [], curX = 0;
    for (var j = 0; j < live.length; j++) {
        var cell = live[j];
        var cw = widths[j];
        if (!cell.isSep) {
            var local = { x: hPad + curX, y: topPad + iconSize - cw, width: cw, height: cw };
            out.push({ item: cell.item, rect: revealed(local, dockWin, revealedY, revealedY) });
        }
        curX += cw + spacing;
    }
    return out;
}

// Where the next minimized tile will land, like macOS aiming the genie at the new slot.
// items: the Dock row in order ({ kind, key, leaving }); a new tile goes just before
// "sep:trash" (newest next to the Trash) or, with no tiles yet, right after "sep:win",
// which also brings in "sep:trash". The centred row grows by delta, so the slot is
// shifted left by delta / 2. x is measured from the current unmagnified row's left edge.
function minimizeSlot(items, icon, spacing, sepW) {
    var live = [], lefts = [], x = 0, hasWin = false;
    for (var i = 0; i < (items || []).length; i++) {
        var it = items[i];
        if (!it || it.leaving) continue;
        live.push(it);
        lefts.push(x);
        x += (it.kind === "sep" ? sepW : icon) + spacing;
        if (it.kind === "win") hasWin = true;
    }
    var rowWidth = live.length ? x - spacing : 0;
    var idx = -1;
    for (var j = 0; j < live.length; j++) {
        if (hasWin && live[j].key === "sep:trash") { idx = j; break; }
        if (!hasWin && live[j].key === "sep:win") { idx = j + 1; break; }
    }
    if (idx < 0) return null;
    var left = idx < live.length ? lefts[idx] : rowWidth + spacing;
    var delta = icon + spacing + (hasWin ? 0 : sepW + spacing);
    return { x: left - delta / 2, width: icon, rowWidth: rowWidth };
}

if (typeof module !== "undefined") module.exports = { valid: valid, same: same, plan: plan, owns: owns, revealed: revealed, restRects: restRects, minimizeSlot: minimizeSlot };
