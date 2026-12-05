// Smart Dock hiding: pure rules from components/DockSmartHide.js. No QML runtime needed.
const H = require('../components/DockSmartHide.js');
let bad = 0;
const fail = msg => { console.error('dock-smart-hide: ' + msg); bad++; };
const eq = (actual, expected, msg) => {
  const a = JSON.stringify(actual), e = JSON.stringify(expected);
  if (a !== e) fail(msg + '\n  expected ' + e + '\n  got      ' + a);
};

// 1920x1080 at 1x, 30 px bar reserved on top, no float gaps; 28 px title bars and 1 px borders.
const mon = { id: 0, name: 'DP-1', x: 0, y: 0, width: 1920, height: 1080, scale: 1, transform: 0,
  reserved: [0, 30, 0, 0], activeWorkspace: { id: 1 }, specialWorkspace: { id: 0 } };
const deco = { border: 1, titlebar: 28 };
const area = H.floatArea(mon, { top: 0, right: 0, bottom: 0, left: 0 });
eq(area, { x: 0, y: 30, w: 1920, h: 1050 }, 'float work area keeps the bar but not the Dock');
eq(H.floatArea({ ...mon, width: 3840, height: 2160, scale: 2 }, null).h, 1050, 'scaled monitors use logical size');
eq(H.monitorBox({ ...mon, transform: 1 }).w, 1080, 'rotated monitors swap width and height');

// A client exactly as hyprlerp edge-tiles it: target box minus title bar and border.
const inBox = (b, tb) => ({ at: [b.x + 1, b.y + 1 + tb], size: [b.w - 2, b.h - 2 - tb] });
const win = (geo, extra) => Object.assign({ mapped: true, hidden: false, floating: true, fullscreen: 0,
  monitor: 0, workspace: { id: 1 }, tags: [] }, geo, extra || {});
const [L, R, BL, BR] = H.snapBoxes(area);

eq(H.placement(win(inBox(L, 28)), area, deco), 'snapped', 'left half with a title bar is snapped');
eq(H.placement(win(inBox(R, 0)), area, deco), 'snapped', 'right half without a title bar is snapped');
eq(H.placement(win(inBox(BL, 28)), area, deco), 'snapped', 'bottom-left quarter is snapped');
eq(H.placement(win(inBox(BR, 28)), area, deco), 'snapped', 'bottom-right quarter is snapped');
eq(H.placement(win({ at: [5, 300], size: [900, 779] }), area, deco), '', 'a hand-placed window over the Dock is not snapped');
eq(H.placement(win(inBox({ ...L, w: L.w + 40 }, 28)), area, deco), '', 'a snapped window resized by hand stops counting');
eq(H.placement(win(inBox({ ...L, y: L.y + 60, h: L.h - 60 }, 28)), area, deco), '', 'dragging the top edge down un-snaps');
eq(H.placement(win({ at: [0, 0], size: [10, 10] }, { floating: false }), area, deco), 'tiled', 'tiled windows count');
eq(H.placement(win({ at: [0, 0], size: [10, 10] }, { fullscreen: 1 }), area, deco), 'fullscreen', 'maximized windows count');
eq(H.placement(win({ at: [0, 0], size: [10, 10] }, { tags: ['lerp-soft-max*'] }), area, deco), 'zoomed', 'zoom-button windows count');

const opts = { gaps: null, deco, smart: () => true, zoneFor: () => 75 };
eq(H.busyMonitors([mon], [win(inBox(L, 28))], opts).busy, { 'DP-1': true }, 'one snapped half hides the Dock');
eq(H.busyMonitors([mon], [win({ at: [5, 300], size: [900, 779] })], opts).busy, {}, 'a manual window over the Dock keeps it shown');
eq(H.busyMonitors([mon], [win({ at: [5, 30], size: [900, 400] }, { floating: false })], opts).busy, {},
  'a tiled window clear of the Dock zone keeps it shown');
eq(H.busyMonitors([mon], [win(inBox(L, 28), { workspace: { id: 2 } })], opts).busy, {}, 'other workspaces do not count');
eq(H.busyMonitors([mon], [win(inBox(L, 28), { minimized: true })], opts).busy, {}, 'minimized windows do not count');
eq(H.busyMonitors([mon], [win(inBox(L, 28))], { ...opts, smart: () => false }).busy, {}, 'non-smart Docks are never busy');
eq(H.busyMonitors([mon], [win({ at: [5, 300], size: [900, 300] }), win(inBox(R, 28))], opts).floaters, 2,
  'free and snapped floating windows keep the geometry poll running');
eq(H.busyMonitors([mon], [win({ at: [0, 0], size: [10, 10] }, { floating: false })], opts).floaters, 0,
  'tiled-only workspaces need no poll');

if (bad) process.exit(1);
console.log('dock-smart-hide: ok');
