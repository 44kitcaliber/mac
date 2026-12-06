// Smart Dock hiding: pure rules from components/DockSmartHide.js. No QML runtime needed.
const H = require('../components/DockSmartHide.js');
let bad = 0;
const fail = msg => { console.error('dock-smart-hide: ' + msg); bad++; };
const eq = (actual, expected, msg) => {
  const a = JSON.stringify(actual), e = JSON.stringify(expected);
  if (a !== e) fail(msg + '\n  expected ' + e + '\n  got      ' + a);
};

const mon = { id: 0, name: 'DP-1', x: 0, y: 0, width: 1920, height: 1080, scale: 1, transform: 0,
  activeWorkspace: { id: 1 }, specialWorkspace: { id: 0 } };
eq(H.monitorBox({ ...mon, width: 3840, height: 2160, scale: 2 }).h, 1080, 'scaled monitors use logical size');
eq(H.monitorBox({ ...mon, transform: 1 }).w, 1080, 'rotated monitors swap width and height');

const win = (placement, extra) => Object.assign({ address: '0xabc', mapped: true, hidden: false, floating: true,
  monitor: 0, workspace: { id: 1 }, at: [5, 300], size: [900, 779], placement }, extra || {});
const opts = { smart: () => true, zoneFor: () => 75 };
const busy = clients => H.busyMonitors([mon], clients, opts);

for (const how of ['left-half', 'right-half', 'bottom-left-quarter', 'bottom-right-quarter', 'maximized', 'fullscreen'])
  eq(busy([win(how)]), { 'DP-1': true }, how + ' hides the Dock');
for (const how of ['top-left-quarter', 'top-right-quarter'])
  eq(busy([win(how)]), {}, how + ' leaves the Dock shown');
eq(busy([win('')]), {}, 'a hand-placed window over the Dock keeps it shown');
eq(busy([win(undefined)]), {}, 'clients without a placement never count');
eq(busy([win('tiled', { floating: false })]), { 'DP-1': true }, 'a tiled window reaching the Dock zone hides it');
eq(busy([win('tiled', { floating: false, at: [5, 30], size: [900, 400] })]), {}, 'a tiled window clear of the Dock zone keeps it shown');
eq(busy([win('left-half', { workspace: { id: 2 } })]), {}, 'windows on hidden workspaces are ignored');
eq(busy([win('left-half', { minimized: true })]), {}, 'minimized windows are ignored');
eq(busy([win('left-half', { monitor: 1 })]), {}, 'windows on other monitors are ignored');
eq(H.busyMonitors([{ ...mon, specialWorkspace: { id: -98 } }], [win('maximized', { workspace: { id: -98 } })], opts),
  { 'DP-1': true }, 'an open special workspace counts');
eq(H.busyMonitors([mon], [win('maximized')], { ...opts, smart: () => false }), {}, 'monitors not in smart mode are skipped');

const cache = [win(''), win('', { address: '0xdef' })];
eq(H.applyPlacementEvent(cache, 'def,left-half'), true, 'a placement event updates its client');
eq(cache[1].placement, 'left-half', 'the event placement is stored');
eq(H.applyPlacementEvent(cache, 'def,left-half'), false, 'a repeated event changes nothing');
eq(H.applyPlacementEvent(cache, 'def,'), true, 'an empty placement un-snaps');
eq(cache[1].placement, '', 'un-snap stores an empty placement');
eq(H.applyPlacementEvent(cache, '123,maximized'), false, 'unknown windows are ignored');
eq(H.applyPlacementEvent(cache, 'garbage'), false, 'malformed events are ignored');

if (bad) { console.error('dock-smart-hide: ' + bad + ' failure(s)'); process.exit(1); }
console.log('dock-smart-hide: ok');
