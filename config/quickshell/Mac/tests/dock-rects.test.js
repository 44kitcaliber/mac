// Dock minimize targets: pure rules in components/DockRects.js, plus a check that DockWindow reports them.
const fs = require('fs');
const path = require('path');
const assert = require('node:assert/strict');
const R = require('../components/DockRects.js');
const win = fs.readFileSync(path.join(__dirname, '..', 'components/DockWindow.qml'), 'utf8');
const dock = fs.readFileSync(path.join(__dirname, '..', 'Dock.qml'), 'utf8');
let bad = 0;
const ok = (c, m) => { if (!c) { console.error('dock-rects: ' + m); bad++; } };
const A = { n: 'a' }, B = { n: 'b' }, C = { n: 'c' };
const r1 = { x: 10, y: 5, width: 40, height: 40 };

let p = R.plan([{ tls: [A, B], rect: r1 }], null, []);
assert.deepEqual(p.set.map(target => target.rect), [r1, r1], 'both windows get the exact icon rect');
assert.equal(p.set[0].tl, A, 'the first window gets a target');
assert.equal(p.set[1].tl, B, 'the second window gets a target');
assert.deepEqual(p.clear, [], 'the initial plan does not clear any targets');
let q = R.plan([{ tls: [A, B], rect: r1 }], null, p.want);
ok(q.set.length === 0 && q.clear.length === 0, 'unchanged rects are not re-sent');
q = R.plan([{ tls: [A], rect: { x: 12, y: 5, width: 40, height: 40 } }], null, p.want);
ok(q.set.length === 1 && q.set[0].tl === A && q.clear.length === 1 && q.clear[0] === B, 'moved icon re-sends, vanished one clears');
q = R.plan([], null, p.want);
ok(q.clear.length === 2, 'icon gone clears all');
q = R.plan([{ tls: [A], rect: { x: 0, y: 0, width: 0, height: 0 } }], null, []);
ok(q.set.length === 0, 'zero rect is never sent');
q = R.plan([{ tls: [A], rect: r1 }, { tls: [A], rect: { x: 90, y: 5, width: 40, height: 40 } }], null, []);
ok(q.set.length === 1 && q.set[0].rect.x === 90, 'later (window) cell wins over the app cell');
q = R.plan([{ tls: [A, C], rect: r1 }], tl => tl === A, []);
ok(q.set.length === 1 && q.set[0].tl === A, 'owns filter limits the windows');
ok(R.owns('DP-1', 'DP-1', ''), 'own monitor');
ok(!R.owns('DP-1', 'DP-2', ''), 'other monitor with per-monitor docks');
ok(R.owns('DP-1', 'DP-2', 'DP-1'), 'single dock takes every monitor');
ok(!R.owns('DP-2', 'DP-3', 'DP-1'), 'a non-chosen dock never takes foreign windows');
// a tucked Dock (slid 120 px below its revealed y=700) reports the revealed rect, not the off-screen one
const cell = { x: 10, y: 4, width: 40, height: 40 };
let tuckedRect = R.revealed(cell, { x: 300, y: 820 }, 820, 700);
let shownRect = R.revealed(cell, { x: 300, y: 700 }, 700, 700);
ok(tuckedRect.y === 704 && tuckedRect.x === 310, 'tucked dock reports the revealed rect');
ok(JSON.stringify(tuckedRect) === JSON.stringify(shownRect), 'tucked and revealed dock give the same rect');
ok(R.revealed(cell, { x: 300, y: 760 }, 760, 700).y === 704, 'mid-slide rect does not move');
ok(/DockRects\.revealed\(/.test(win), 'DockWindow reports rects through the revealed helper');
ok(/setRectangle\(win,/.test(win) && /unsetRectangle\(\)/.test(win), 'DockWindow does not call setRectangle/unsetRectangle');
const destroy = /Component\.onDestruction:\s*\{([\s\S]*?)\n {4}\}/.exec(win);
ok(destroy && /win\.rectsSent\[\w+\]\.tl\.unsetRectangle\(\)/.test(destroy[1]),
   'DockWindow does not clear sent rectangles in its destruction handler');
const variants = /Variants\s*\{([\s\S]*?)\n {4}\}/.exec(dock);
ok(variants && /required property var modelData/.test(variants[1]) && /screenInfo:\s*modelData/.test(variants[1]),
   'Dock.qml Variants delegate missing required property var modelData');
// Minimize aims at the next minimized tile's slot (macOS), not at the app icon.
const I = 48, S = 4, SEP = 9;
const app = k => ({ kind: 'app', key: k }), sep = k => ({ kind: 'sep', key: k }), tile = k => ({ kind: 'win', key: k });
// [a][b] | [trash]: the first tile lands where trash was, with a new separator; row grows by I+S+SEP+S.
let slot = R.minimizeSlot([app('a'), app('b'), sep('sep:win'), app('__trash')], I, S, SEP);
let d0 = I + S + SEP + S;
ok(slot && slot.rowWidth === 2 * (I + S) + SEP + S + I, 'row width of the current Dock');
ok(slot && slot.x === 2 * (I + S) + SEP + S - d0 / 2, 'first tile slot sits right of the app separator, row recentred');
ok(slot && slot.width === I, 'slot is one icon wide');
// with tiles: the newest goes just before the Trash separator; only one icon is added.
slot = R.minimizeSlot([app('a'), sep('sep:win'), tile('w1'), sep('sep:trash'), app('__trash')], I, S, SEP);
ok(slot && slot.x === (I + S) + (SEP + S) + (I + S) - (I + S) / 2, 'next tile slot is next to the Trash');
// leaving cells take no room in the final layout
slot = R.minimizeSlot([app('a'), Object.assign(app('gone'), { leaving: true }), sep('sep:win'), app('__trash')], I, S, SEP);
ok(slot && slot.x === (I + S) + SEP + S - d0 / 2, 'leaving cells are ignored');
// no tail at all: the slot follows the row end
slot = R.minimizeSlot([app('a'), sep('sep:win')], I, S, SEP);
ok(slot && slot.x === (I + S) + SEP + S - d0 / 2, 'slot after the separator with no tail');
ok(R.minimizeSlot([app('a')], I, S, SEP) === null, 'no window separator, no slot');
ok(/DockRects\.minimizeSlot\(/.test(win) && /host\.minimizeTilesOn\(/.test(win), 'DockWindow reports the minimize slot only when tiles are on');
ok(/function minimizeTilesOn\(/.test(dock) && /function isMinimizedTl\(/.test(dock), 'Dock.qml lacks minimizeTilesOn/isMinimizedTl');
if (bad) process.exit(1);
console.log('dock-rects: ok');
