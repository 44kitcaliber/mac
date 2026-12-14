// Unit tests for Dock.dockCfgFor(): per-display overlays + lite/reduce-motion/reduce-transparency policy.
const fs = require('fs');
const path = require('path');

const root = path.join(__dirname, '..');
const dock = fs.readFileSync(path.join(root, 'Dock.qml'), 'utf8');
let bad = 0;
const ok = (cond, msg) => { if (!cond) { console.error(msg); bad++; } };

function functionSource(src, name) {
  const m = new RegExp('function\\s+' + name + '\\s*\\(').exec(src);
  if (!m) return null;
  const open = src.indexOf('{', m.index);
  let depth = 0;
  for (let i = open; i < src.length; i++) {
    const c = src[i];
    if (c === '"' || c === "'" || c === '`') {
      const q = c;
      for (i++; i < src.length; i++) {
        if (src[i] === '\\') i++;
        else if (src[i] === q) break;
      }
      continue;
    }
    if (c === '/' && src[i + 1] === '/') { i = src.indexOf('\n', i); if (i < 0) break; continue; }
    if (c === '/' && src[i + 1] === '*') { const e = src.indexOf('*/', i + 2); i = e < 0 ? src.length : e + 1; continue; }
    if (c === '{') depth++;
    else if (c === '}' && --depth === 0) return src.slice(m.index, i + 1);
  }
  return null;
}

const policyKeys = ['desktopIcons', 'showThumbs', 'windowCapture',
  'magnificationEnabled', 'bounceOnLaunch'];
const cfgSource = functionSource(dock, 'dockCfgFor');
ok(cfgSource, 'Dock.dockCfgFor is not parseable');

function cfgHarness(opts) {
  const global = opts.global || {};
  const overlays = opts.overlays || {};
  const Settings = {
    generation: 7,
    glass: opts.glass || {},
    bar: opts.bar || {},
    forScreen(section, name) {
      return Object.assign({ _screen: name, _overlay: !!overlays[name] }, global, overlays[name] || {});
    }
  };
  const root = {
    dockCfgGen: -1,
    dockCfgCache: {},
    litePolicy: (opts.bar || {}).profile === 'lite',
    reduceMotionPolicy: (opts.bar || {}).reduceMotion === true
  };
  const fn = new Function('root', 'Settings', cfgSource + '\nreturn dockCfgFor;')(root, Settings);
  return { root, call: name => fn.call(root, name) };
}

const allOn = { desktopIcons: true, showThumbs: true, windowCapture: true,
  magnificationEnabled: true, bounceOnLaunch: true };

let h = cfgHarness({ global: allOn, bar: { profile: 'full' }, glass: {} });
let full = h.call('DP-1');
for (const k of policyKeys) ok(full[k] === true, 'the full profile changed user-owned ' + k);

h = cfgHarness({ global: allOn, overlays: { 'DP-2': { showThumbs: false, windowCapture: false, iconSize: 72 } },
                 bar: { profile: 'full' } });
let dp2 = h.call('DP-2');
ok(dp2.iconSize === 72, 'the per-display overlay lost its icon size');
ok(dp2.showThumbs === false && dp2.windowCapture === false,
   'a per-display overlay no longer turns previews/capture off');

h = cfgHarness({ global: allOn, overlays: { 'DP-1': allOn }, bar: { profile: 'lite' } });
let lite = h.call('DP-1');
ok(lite.desktopIcons === false && lite.showThumbs === false && lite.windowCapture === false,
   'the lite profile does not win over global/overlay desktop icons, previews and capture');
ok(lite.magnificationEnabled === true && lite.bounceOnLaunch === true,
   'the lite profile changed values it does not own');
const cached = h.root.dockCfgCache['DP-1'];
ok(cached.desktopIcons === true && cached.showThumbs === true && cached.windowCapture === true,
   'dockCfgFor mutated the cached store config');
h.root.litePolicy = false;
const unlite = h.call('DP-1');
ok(unlite.desktopIcons === true && unlite.showThumbs === true && unlite.windowCapture === true,
   'turning lite off does not restore the user-owned values');
ok(unlite !== cached, 'dockCfgFor returns the cached object instead of a copy');

h = cfgHarness({ global: allOn, overlays: { 'DP-1': allOn }, bar: { profile: 'full' },
                 glass: { reduceTransparency: true } });
const rt = h.call('DP-1');
ok(rt.windowCapture === false, 'reduce transparency does not win over the overlay capture setting');
ok(rt.showThumbs === true, 'reduce transparency wrongly turns previews off');

h = cfgHarness({ global: allOn, overlays: { 'DP-1': allOn }, bar: { profile: 'full', reduceMotion: true } });
const rm = h.call('DP-1');
ok(rm.magnificationEnabled === false && rm.bounceOnLaunch === false,
   'reduce motion does not win over the overlay magnification/bounce settings');
ok(rm.showThumbs === true, 'reduce motion wrongly turns previews off');

if (bad) process.exit(1);
console.log('dock-metrics: ok');
