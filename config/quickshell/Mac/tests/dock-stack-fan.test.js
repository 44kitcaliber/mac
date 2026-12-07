// Dock stack Fan geometry and motion (components/DockStackFan.js), ported from WacOS pilhas.rs.
const F = require('../components/DockStackFan.js');

let bad = 0;
const fail = msg => { console.error('dock-stack-fan: ' + msg); bad++; };
const near = (a, e, msg, tol = 0.01) => { if (!(Math.abs(a - e) <= tol)) fail(`${msg}: expected ${e}, got ${a}`); };

// 1080 px screen with a 30 px menu bar: the anchor sits 4 px above a Dock top at y = 1003.
if (F.capacity(999, 30) !== 10) fail('a 1080 px screen holds the full 10 files');
if (F.capacity(300, 30) !== 2) fail('a short screen shrinks the fan to what fits under the bar');
if (F.capacity(80, 30) !== 1) fail('the fan always shows at least one file');

const c0 = F.center(0, 500, 999, F.CURVE), c3 = F.center(3, 500, 999, F.CURVE);
near(c0.x, 500, 'slot 0 sits over the tile');
near(c0.y, 999 - F.BOTTOM - F.ITEM / 2, 'slot 0 sits BOTTOM above the anchor');
near(c3.x - c0.x, F.CURVE * 9, 'the arc bends right by CURVE * n^2');
near(c0.y - c3.y, 3 * F.ITEM, 'slots are one ITEM apart');

near(F.curve(10, 2000), F.CURVE, 'room to the right keeps the full curve');
const k = F.curve(10, 60);
if (!(k < F.CURVE && k >= 0)) fail('a tile near the right edge flattens the arc');
near(F.center(10, 0, 0, k).x + F.ICON / 2, 60 - 6, 'the top slot stays EDGE px inside the screen', 0.01);
near(F.curve(4, 0), 0, 'no room gives a straight column');

near(F.progress(0, 0, false), 0, 'opening starts at the tile');
if (F.progress(3, 40, false) !== 0) fail('upper slots start after a stagger');
if (!(F.progress(0, 300, false) > 1)) fail('the open spring overshoots');
near(F.progress(0, 1500, false), 1, 'the open spring settles', 0.001);
near(F.progress(5, 0, true), 1, 'closing starts from the open fan');
near(F.progress(5, F.CLOSE_MS, true), 0, 'closing ends at the tile');
if (F.settled(300, 4, false) || !F.settled(500, 4, false)) fail('opening settles after the last slot');
if (!F.settled(F.CLOSE_MS + 20, 4, true)) fail('closing settles after CLOSE_MS');

near(F.tileCenterX(600, 10, { x: 300, width: 61 }), 940.5, 'tile centre from Dock, Row and cell');
near(F.tileCenterX(600, 10, { x: 340, width: 92, dx: -4, pinShift: 12 }), 1004, 'tile centre includes the magnified width and the cell translation');
near(F.labelWidth(40), 62, 'label pads its text');
near(F.labelWidth(900), F.LABEL_MAX_W, 'long names are capped');

const widths = [62, 80, 100];
const hc = F.center(1, 500, 999, F.CURVE);
if (F.hit(hc.x, hc.y, 500, 999, F.CURVE, widths) !== 1) fail('the icon hits its slot');
if (F.hit(hc.x - F.ICON / 2 - F.LABEL_GAP - 70, hc.y, 500, 999, F.CURVE, widths) !== 1) fail('the label hits its slot');
if (F.hit(hc.x + F.ICON, hc.y, 500, 999, F.CURVE, widths) !== -1) fail('right of the icon is empty');
if (F.hit(500, 999 + 5, 500, 999, F.CURVE, widths) !== -1) fail('below slot 0 is empty');

if (bad) process.exit(1);
console.log('dock-stack-fan: ok');
