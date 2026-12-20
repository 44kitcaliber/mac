// Dock stack geometry and motion (components/DockStackFan.js), after macOS Tahoe 26.7.3's Dock.
const F = require('../components/DockStackFan.js');

let bad = 0;
const fail = msg => { console.error('dock-stack-fan: ' + msg); bad++; };
const near = (a, e, msg, tol = 0.01) => { if (!(Math.abs(a - e) <= tol)) fail(`${msg}: expected ${e}, got ${a}`); };
const eq = (a, e, msg) => { if (JSON.stringify(a) !== JSON.stringify(e)) fail(`${msg}: expected ${JSON.stringify(e)}, got ${JSON.stringify(a)}`); };

// Stage: 1920x1080, 30 px menu bar, 70 px Dock -> 80 % of 1920 x 980.
const st = F.stage(1920, 1080, 30, 70, false);
eq(st, { w: 1536, h: 784 }, 'stage is 80 % of the screen minus the menu bar and the Dock');
eq(F.stage(1920, 1080, 30, 70, true), { w: 1480, h: 840 }, 'a side Dock takes its thickness off the width');
eq(F.slots(st.h), 12, 'a 1080 px screen holds 12 Fan slots (floor(0.8 * 980 / 64))');
eq(F.slots(40), 1, 'the Fan always has a slot');

// The circle: d = 3000 - floor(sqrt(3000^2 - y^2)), y = 32 + 64 i; 64 px pitch.
eq(F.ITEM, 64, 'item is 64');
eq(F.ICON, 64, 'icon fills the item');
eq(F.rise(0), 32, 'slot 0 sits 32 above the anchor');
eq(F.rise(11), 736, 'the 12th slot is 736 above');
eq(F.bend(736), 92, 'the 12th slot bends 92 right');
eq(F.bend(288), 14, 'the 5th slot bends 14 right');
eq(F.bend(32), 1, 'slot 0 bends 1 right');
near(F.tiltDeg(11), Math.asin(736 / 3000) * 180 / Math.PI, 'tilt is asin(y / R)', 1e-9);
near(F.tiltDeg(11), 14.2, 'the 12th slot leans ~14.2 deg', 0.05);
near(F.tiltDeg(4), 5.5, 'the 5th slot leans ~5.5 deg', 0.05);
if (!(F.tiltDeg(11, 0.5) < F.tiltDeg(11) && F.tiltDeg(11, 0) === 0)) fail('a flattened arc leans less, a straight column not at all');

const ay = F.anchorY(1014);
near(ay - F.rise(0), 1014 - 58, "item 0's centre sits 58 above the tile's top");
const c0 = F.center(0, 500, ay), c3 = F.center(3, 500, ay);
near(c0.x, 501, 'slot 0 sits over the tile');
near(c0.y - c3.y, 3 * 64, 'slots are 64 apart, no gap');
near(c3.x - 500, F.bend(224), 'slot 3 is on the circle');

// Arc motion: starts at the tile, ends on the slot, stays on the circle in between.
const a0 = F.along(11, 0, 500, ay), a1 = F.along(11, 1, 500, ay), ah = F.along(11, 0.5, 500, ay);
near(a0.x, 500, 'the arc starts at the tile (x)');
near(a0.y, ay, 'the arc starts at the tile (y)');
near(a0.rot, 0, 'the arc starts upright');
near(a1.x, F.center(11, 500, ay).x, 'the arc ends on the slot (x)', 1e-9);
near(a1.y, F.center(11, 500, ay).y, 'the arc ends on the slot (y)', 1e-9);
near(a1.rot, F.tiltDeg(11), 'the arc ends at the slot tilt', 1e-9);
near(Math.hypot(ah.x - (500 + 3000), ah.y - ay), 3000, 'mid-move it rides the R = 3000 circle', 1);

// Edge: room to the right keeps the circle; a tile near the edge flattens it so the top slot stays inside.
eq(F.flatten(12, 2000), 1, 'room to the right keeps the full circle');
const k = F.flatten(12, 80);
if (!(k < 1 && k >= 0)) fail('a tile near the right edge flattens the arc');
near(F.center(11, 0, 0, k).x + 32, 80 - F.EDGE, 'the top slot stays EDGE px inside the screen', 0.01);
eq(F.flatten(4, 0), 0, 'no room gives a straight column');

// Overflow: 24 files in 12 slots shows 11 files and "13 More in Files"; a fitting folder ends in "Open in Files".
eq(F.fanSplit(24, 12), { files: 11, more: 13 }, '24 files in 12 slots');
eq(F.fanSplit(11, 12), { files: 11, more: 0 }, '11 files and the button fill 12 slots');
eq(F.fanSplit(12, 12), { files: 11, more: 1 }, 'one over shows "1 More in Files"');
eq(F.fanSplit(0, 12), { files: 0, more: 0 }, 'an empty folder shows the button');

// Automatic: Fan only when every file plus the button fits; a side Dock is always a Grid.
eq(F.viewFor('auto', 11, 12, false), 'fan', 'Automatic: 12 slots fit 11 files');
eq(F.viewFor('auto', 12, 12, false), 'grid', 'Automatic: 13 slots do not fit');
eq(F.viewFor('auto', 24, 12, false), 'grid', 'Automatic: 24-file Downloads is a Grid');
eq(F.viewFor('fan', 24, 12, false), 'fan', 'Fan stays a Fan');
eq(F.viewFor('fan', 3, 12, true), 'grid', 'a side Dock shows a Grid even when Fan is chosen');
eq(F.viewFor('grid', 1, 12, false), 'grid', 'Grid stays a Grid');
eq(F.viewFor('list', 1, 12, false), 'list', 'List is a menu');

// Motion: one 0.25 s ease-in-out, scale max(p, eps), opacity p; the close runs it backwards.
eq(F.OPEN_MS, 250, 'open takes 0.25 s');
eq(F.SLOW_MS, 5000, 'Shift slows it to 5 s');
near(F.ease(0.5), 0.5, 'ease-in-out is symmetric', 1e-6);
if (!(F.ease(0.1) < 0.1 && F.ease(0.9) > 0.9)) fail('ease-in-out starts and ends slowly');
near(F.progress(0, false), 0, 'opening starts at the tile');
near(F.progress(125, false), 0.5, 'half way at half time', 1e-6);
near(F.progress(250, false), 1, 'opening ends in place');
near(F.progress(2500, false, 5000), 0.5, 'slow motion stretches the same curve', 1e-6);
near(F.progress(0, true), 1, 'closing starts from the open stack');
near(F.progress(250, true), 0, 'closing ends at the tile');
near(F.opacity(100, false), F.progress(100, false), 'opening fades in with the progress');
near(F.opacity(150, true), 1, 'closing holds its opacity until D - 50 ms');
near(F.opacity(250, true), 0.5, 'then fades over 100 ms');
near(F.opacity(300, true), 0, 'and is gone at D + 50 ms');
near(F.scaleAt(0), 0.001, 'scale never reaches zero');
near(F.scaleAt(0.4), 0.4, 'scale follows the progress');
if (F.settled(200, false) || !F.settled(250, false)) fail('opening settles at D');
if (F.settled(260, true) || !F.settled(300, true)) fail('closing settles after the fade');

// Label pill: text (max 500) + 13 px each side.
eq(F.labelWidth(40), 66, 'label pads its text by 13 each side');
eq(F.labelWidth(40.2), 67, 'label width rounds the text up');
eq(F.labelWidth(900), 526, 'long names stop at 500');

// Hit testing follows the tilt; the pill sits LEFT of the icon (right in RTL).
const widths = [66, 80, 100, 120, 140, 160, 180, 200, 220, 240, 260, 90];
const h11 = F.center(11, 500, ay);
if (F.hit(h11.x, h11.y, 500, ay, 1, widths) !== 11) fail('the icon hits its slot');
const t = F.tiltDeg(11) * Math.PI / 180, back = 32 + 5 + 40;
if (F.hit(h11.x - back * Math.cos(t), h11.y - back * Math.sin(t), 500, ay, 1, widths) !== 11) fail('the tilted label hits its slot');
if (F.hit(h11.x + 40, h11.y, 500, ay, 1, widths) !== -1) fail('right of the icon is empty');
if (F.hit(h11.x + 40, h11.y, 500, ay, 1, widths, true) !== 11) fail('RTL: the label is right of the icon');
if (F.hit(500, ay + 40, 500, ay, 1, widths) !== -1) fail('below slot 0 is empty');

near(F.tileCenterX(600, 10, { x: 300, width: 61 }), 940.5, 'tile centre from Dock, Row and cell');
near(F.tileCenterX(600, 10, { x: 340, width: 92, dx: -4, pinShift: 12 }), 1004, 'tile centre includes the magnified width and the cell translation');

// Grid (DOCKStackGridLayer _sizeForStage:): 24 files on the 1080p stage is 5x5 cells of 128.
const g = F.grid(24, st.w, st.h);
eq([g.n, g.cols, g.rows, g.cell, g.image, g.scroll], [25, 5, 5, 128, 100, false], '24 files: 5x5 cells of 128, image 100');
eq([g.width, g.height], [5 * 128 + 34, 5 * 128 + 54], 'panel is cols*cell+34 x rows*cell+54');
const g10 = F.grid(9, st.w, st.h);
eq([g10.cols, g10.rows], [5, 2], '10 cells: 4x3 has a short last row (2 < 3 rows), so 5x2');
eq((({ cols, rows }) => [cols, rows])(F.grid(4, st.w, st.h)), [3, 2], '5 cells: 3x2');
eq((({ cols, rows }) => [cols, rows])(F.grid(2, st.w, st.h)), [3, 1], '3 cells: 2x2 with 1 < 2 left over becomes 3x1');
eq((({ cols, rows }) => [cols, rows])(F.grid(0, st.w, st.h)), [1, 1], 'an empty folder is the button alone');
const big = F.grid(200, st.w, st.h);
eq([big.n, big.scroll, big.totalRows], [45, true, Math.ceil(201 / big.cols)], '200 files: the 9x5 fit scrolls the rest');
eq(big.width, big.cols * big.cell + 34 + F.GRID_SCROLL_W, 'a scrolling grid makes room for its scrollbar');
if (!(big.rows * big.cell <= st.h)) fail('the visible rows fit the stage');
const small = F.grid(24, 600, 400);
eq(small.cell, Math.min(Math.floor(400 / small.rows), 128), 'a short stage shrinks the square cell to its height');
eq(F.gridX(960, 674, 1920), 623, 'the panel centres on the tile');
eq(F.gridX(20, 674, 1920), 30, 'it stays 30 px inside the left edge');
eq(F.gridX(1910, 674, 1920), 1920 - 30 - 674, 'and 30 px inside the right edge');

if (bad) process.exit(1);
console.log('dock-stack-fan: ok');
