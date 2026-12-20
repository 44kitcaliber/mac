// Help-menu search (macOS Tahoe): finds items anywhere in the focused app's menu tree
// (DBusMenu or GMenu, via LerpSystem.AppMenuModel items) and describes the "show me" pointer.
// Pure helpers, shared by AppMenuPopover / HelpShowcase and the node tests.

// Style sources per category, like the Dock style sources. "lerp" keeps the plain Help menu.
var SOURCES = ["lerp", "tahoe"];
// "backing": Lerp dims the Help menu with a near-opaque backing while it shows an item; Tahoe
// keeps the plain glass (no dimming).
var CATEGORIES = ["search", "pointer", "backing"];
var STYLE_KEYS = { search: "helpSearchStyle", pointer: "helpPointerStyle", backing: "helpBackingStyle" };

function sourceOf(cfg, category) {
    var v = cfg ? cfg[STYLE_KEYS[category]] : undefined;
    return SOURCES.indexOf(v) >= 0 ? v : "lerp";
}

function overall(cfg) {
    var first = sourceOf(cfg, CATEGORIES[0]);
    for (var i = 1; i < CATEGORIES.length; i++) if (sourceOf(cfg, CATEGORIES[i]) !== first) return "mixed";
    return first;
}

function presetPatch(source) {
    var out = {};
    for (var i = 0; i < CATEGORIES.length; i++) out[STYLE_KEYS[CATEGORIES[i]]] = source;
    return out;
}

// Title of the Help menu in the languages Lerp ships plus common app translations.
var HELP_TITLES = ["help", "hilfe", "aide", "ayuda", "aiuto", "ajuda", "hulp", "hjälp", "hjelp", "hjælp",
    "hjálp", "apua", "abi", "pomoc", "nápověda", "nápoveda", "súgó", "ajutor", "pomoč", "pomoć", "помоћ",
    "βοήθεια", "справка", "помощь", "довідка", "допомога", "помощ", "yardım", "עזרה", "مساعدة", "راهنما",
    "सहायता", "ช่วยเหลือ", "trợ giúp", "bantuan", "tulong", "ヘルプ", "帮助", "幫助", "說明", "说明", "도움말", "?"];

function normalize(s) {
    return String(s === undefined || s === null ? "" : s).toLowerCase()
        .replace(/…/g, "").replace(/\.\.\.$/, "").replace(/\s+/g, " ").trim();
}

function isHelpTitle(label) {
    return HELP_TITLES.indexOf(normalize(label)) >= 0;
}

function childrenOf(item) {
    var c = item ? item.children : null;
    return c && c.length !== undefined ? c : [];
}

function usable(item) {
    return !!item && item.visible !== false && item.separator !== true && normalize(item.label) !== "";
}

// Menu items whose path (top-level title, submenus, leaf) contains every word of the query.
// Leaves only; disabled items are listed (Tahoe does) but cannot be activated. The Help menu
// itself is skipped. Each result: { item, path: [top, ..., leaf], title, enabled }.
// The title is "Parent > Leaf" for items in a submenu and just the leaf in a top-level menu.
function search(roots, query, opts) {
    var o = opts || {};
    var limit = o.limit > 0 ? o.limit : 20;
    var maxDepth = o.maxDepth > 0 ? o.maxDepth : 8;
    var budget = o.budget > 0 ? o.budget : 5000;
    var q = normalize(query);
    if (q === "") return [];
    var words = q.split(" ");
    var hits = [];
    var order = 0;

    function score(leaf, hay) {
        for (var w = 0; w < words.length; w++) if (hay.indexOf(words[w]) < 0) return -1;
        if (leaf.indexOf(q) === 0) return 0;
        var starts = true, inLeaf = true;
        for (var k = 0; k < words.length; k++) {
            var at = leaf.indexOf(words[k]);
            if (at < 0) { inLeaf = false; starts = false; break; }
            if (at > 0 && leaf.charAt(at - 1) !== " ") starts = false;
        }
        return starts ? 1 : (inLeaf ? 2 : 3);
    }

    function walk(item, path, hay, depth) {
        if (--budget < 0) return;
        var label = normalize(item.label);
        var here = path.concat([item]);
        var text = hay === "" ? label : hay + " " + label;
        var kids = childrenOf(item);
        if (item.hasChildren || kids.length > 0) {
            if (depth >= maxDepth) return;
            for (var i = 0; i < kids.length; i++) if (usable(kids[i])) walk(kids[i], here, text, depth + 1);
            return;
        }
        if (path.length === 0) return;   // a top-level entry without a menu
        var s = score(label, text);
        if (s < 0) return;
        var parent = path.length > 1 ? path[path.length - 1] : null;
        hits.push({
            item: item,
            path: here,
            title: parent ? String(parent.label) + " > " + String(item.label) : String(item.label),
            enabled: item.enabled !== false,
            score: s,
            order: order++
        });
    }

    for (var r = 0; r < (roots ? roots.length : 0); r++) {
        var root = roots[r];
        if (!usable(root) || isHelpTitle(root.label) || (o.exclude && root === o.exclude)) continue;
        walk(root, [], "", 0);
    }
    hits.sort(function (a, b) { return a.score - b.score || a.order - b.order; });
    return hits.slice(0, limit);
}

// Submenus that report children but have none loaded yet (DBusMenu apps that fill a submenu on
// AboutToShow). Opening the search asks each of them once so the tree is complete.
function unloaded(roots, cap) {
    var out = [], max = cap > 0 ? cap : 64;
    function walk(item, depth) {
        if (out.length >= max || depth > 8) return;
        var kids = childrenOf(item);
        if (item.hasChildren && kids.length === 0) { out.push(item); return; }
        for (var i = 0; i < kids.length; i++) if (usable(kids[i])) walk(kids[i], depth + 1);
    }
    for (var r = 0; r < (roots ? roots.length : 0); r++) if (usable(roots[r]) && !isHelpTitle(roots[r].label)) walk(roots[r], 0);
    return out;
}

// --- "Show me" pointer (SCTShowcaseWindow 116x56, art 100x32), all in points.
var POINTER_W = 116, POINTER_H = 56, ART_W = 100, ART_H = 32;

function overlaps(x, w, top, bottom, r) {
    return !!r && x < r.x + r.w && x + w > r.x && top < r.y + r.h && bottom > r.y;
}

// Window origin for an item rect: right of the row (tip pointing left) unless that runs off screen
// or, when `avoid` (the Help menu's rect) is given, would cover it while the left side would not.
function pointerPlacement(itemLeft, itemRight, itemMidY, screenW, avoid) {
    var y = itemMidY - POINTER_H / 2, top = itemMidY - ART_H / 2, bottom = itemMidY + ART_H / 2;
    var rx = itemRight - 12, lx = itemLeft + 12 - POINTER_W;
    var rightFits = rx + POINTER_W <= screenW, leftFits = lx >= 0;
    var rightClear = !overlaps(rx + (POINTER_W - ART_W) / 2, ART_W, top, bottom, avoid);
    var leftClear = !overlaps(lx + (POINTER_W - ART_W) / 2, ART_W, top, bottom, avoid);
    var right = rightFits && (rightClear || !leftFits || !leftClear);
    if (!rightFits && !leftFits) right = true;
    return { right: right, x: right ? rx : lx, y: y };
}

// x for a menu opened on the "show me" path, which sits behind the Help menu: the first candidate
// (clamped to the screen like MenuPopoverBase) whose marked row is not under `avoid` and which does
// not cover the earlier menus on the path (`parents`: [{ x, y, w, h }], `top`/`bottom` this menu's own
// extent; a cascade's usual 4 pt overlap is allowed); else the first candidate.
function placeMenu(candidates, w, rowTop, rowBottom, avoid, screenW, parents, top, bottom) {
    var first = null;
    for (var i = 0; i < candidates.length; i++) {
        var c = candidates[i];
        if (c === undefined || c === null || isNaN(c)) continue;
        var x = Math.round(Math.max(6, Math.min(screenW - w - 6, c)));
        if (first === null) first = x;
        if (overlaps(x, w, rowTop, rowBottom, avoid)) continue;
        var covers = false;
        for (var k = 0; parents && k < parents.length && !covers; k++) covers = overlaps(x + 6, w - 12, top, bottom, parents[k]);
        if (!covers) return x;
    }
    return first === null ? 6 : first;
}

// Pop: 0.2 s linear triangle, scale 1 -> 1.1 (at 0.1 s) -> 1.
function popScale(t) {
    var p = Math.max(0, Math.min(1, t / 0.2));
    return p < 0.5 ? 1 + 0.2 * p : 1 + 0.2 * (1 - p);
}

// Bob: 2 pt circle, one turn per 1/0.6 s, sampled at 15 fps, starting 1/6 s after the pop.
// Returns the art's top-left inside the pointer window (Qt y-down) for time t (s) since the pop began.
function pointerOffset(t, right) {
    var s = t < 0.2 ? popScale(t) : 1;
    var x = (POINTER_W - ART_W * s) / 2, y = (POINTER_H - ART_H * s) / 2;
    var tb = t - 0.2 - 1 / 6;
    if (tb < 0) return { x: x, y: y, scale: s };
    tb = Math.floor(tb * 15) / 15;
    var p = (0.6 * tb) % 1 + (right ? -0.25 : 0.25);
    return {
        x: x + (right ? 2 : -2) + 2 * Math.sin(2 * Math.PI * p),
        y: y - 2 * Math.cos(2 * Math.PI * p),
        scale: 1
    };
}

if (typeof module !== "undefined") module.exports = {
    SOURCES: SOURCES, CATEGORIES: CATEGORIES, STYLE_KEYS: STYLE_KEYS, sourceOf: sourceOf, overall: overall,
    presetPatch: presetPatch, isHelpTitle: isHelpTitle, normalize: normalize, search: search, unloaded: unloaded,
    pointerPlacement: pointerPlacement, placeMenu: placeMenu, popScale: popScale, pointerOffset: pointerOffset,
    POINTER_W: POINTER_W, POINTER_H: POINTER_H, ART_W: ART_W, ART_H: ART_H
};
