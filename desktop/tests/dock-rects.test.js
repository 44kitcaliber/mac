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
ok(R.owns('eDP-1', '', '', true), 'single active screen claims unsynced windows');
ok(!R.owns('eDP-1', '', '', false), 'multi-screen dock does not claim unsynced windows');
ok(!R.owns('eDP-1', 'DP-1', '', true), 'single screen flag never overrides known other monitor');
// a tucked Dock (slid 120 px below its revealed y=700) reports the revealed rect, not the off-screen one
const cell = { x: 10, y: 4, width: 40, height: 40 };
let tuckedRect = R.revealed(cell, { x: 300, y: 820 }, 820, 700);
let shownRect = R.revealed(cell, { x: 300, y: 700 }, 700, 700);
ok(tuckedRect.y === 704 && tuckedRect.x === 310, 'tucked dock reports the revealed rect');
ok(JSON.stringify(tuckedRect) === JSON.stringify(shownRect), 'tucked and revealed dock give the same rect');
ok(R.revealed(cell, { x: 300, y: 760 }, 760, 700).y === 704, 'mid-slide rect does not move');
// analytical restRects ignores leaving items, matches centered Row geometry, and honors pluginsRoom
const layout = { surfaceWidth: 1536, surfaceHeight: 184, iconSize: 57, spacing: 6, sepWidth: 9, hPad: 10, topPad: 8, bottomPad: 9, margin: 6, pluginsRoom: 0 };
const items = [
    { kind: 'app', key: 'a' },
    { kind: 'sep', key: 'sep:1' },
    { kind: 'app', key: 'b', leaving: true },
    { kind: 'app', key: 'c' },
];
const placed = R.restRects(items, layout);
assert.equal(placed.length, 2, 'leaving and sep items are excluded from restRects output');
// rowW = 2*57 + 1*9 + 2*6 = 135; rowLeft = (1536 - 135) / 2 = 700.5; y = 184 - 6 - 9 - 57 = 112
assert.equal(placed[0].rect.x, 700.5, 'first app rest x matches centered Row');
assert.equal(placed[0].rect.y, 112, 'rest y matches revealed icon top');
assert.equal(placed[1].rect.x, 700.5 + 57 + 6 + 9 + 6, 'second app advances past sep and ignores leaving cell');
const placedWithPlugins = R.restRects(items, Object.assign({}, layout, { pluginsRoom: 40 }));
assert.equal(placedWithPlugins[0].rect.x, 700.5 - 20, 'pluginsRoom shifts centered Row left by pluginsRoom/2');
// hover magnification tracks the visual magnified icon while keeping bottom-alignment
const hoverCenter = placed[0].rect.x + layout.iconSize / 2;
const mag = R.restRects(items, Object.assign({}, layout, { hover: { mx: hoverCenter, effMag: 1.5, magRadius: 163.8 } }));
assert.equal(Math.round(mag[0].rect.width * 10) / 10, 85.5, 'hovered icon magnifies to iconSize * effMag');
assert.equal(Math.round((mag[0].rect.y + mag[0].rect.height) * 10) / 10, 112 + 57, 'magnified icon stays bottom-aligned with rest icon');
assert.ok(mag[1].rect.x > placed[1].rect.x, 'neighbor icon shifts right when left icon magnifies');
ok(/DockRects\.restRects\(/.test(win), 'DockWindow reports rects through the analytical restRects helper');
ok(/setRectangle\(win,/.test(win) && /unsetRectangle\(\)/.test(win), 'DockWindow does not call setRectangle/unsetRectangle');
const destroy = /Component\.onDestruction:\s*\{([\s\S]*?)\n {4}\}/.exec(win);
ok(destroy && /win\.rectsSent\[\w+\]\.tl\.unsetRectangle\(\)/.test(destroy[1]),
   'DockWindow does not clear sent rectangles in its destruction handler');
const variants = /Variants\s*\{([\s\S]*?)\n {4}\}/.exec(dock);
ok(variants && /required property var modelData/.test(variants[1]) && /screenInfo:\s*modelData/.test(variants[1]),
   'Dock.qml Variants delegate missing required property var modelData');
if (bad) process.exit(1);
console.log('dock-rects: ok');
