// Manifest validation (pure JS) must reject the cases the host depends on.
const fs = require('fs'), vm = require('vm'), path = require('path');
const { resolveAsset } = require('./_siblings');
function loadLib(rel, extra) {
  const code = fs.readFileSync(resolveAsset(rel), 'utf8').replace(/^\.(?:pragma|import)\b.*$/gm, '');
  const sandbox = Object.assign({ console }, extra);
  vm.createContext(sandbox);
  vm.runInContext(code, sandbox);
  return sandbox;
}
const Placement = loadLib('plugins/Placement.js');
const sandbox = loadLib('plugins/Manifest.js', { Placement });
const { validate } = sandbox;
const coerce = sandbox.coerceSetting;

function base(over) {
  return Object.assign({
    schemaVersion: 1, apiVersion: 1, id: 'org.example.weather', name: 'Weather',
    version: '1.0.0', kinds: ['bar-widget'],
    entryPoints: { barWidget: 'Bar.qml' }
  }, over || {});
}
function ok(m, builtin) {
  const r = validate(m, '', builtin === true);
  if (!r.ok) { console.error('expected valid, got', r.errors); process.exit(1); }
}
function bad(m, msg) {
  const r = validate(m, '', false);
  if (r.ok) { console.error('expected invalid:', msg); process.exit(1); }
}
ok(base());
ok(base({ kinds: ['panel', 'service'], entryPoints: { panel: 'P.qml', service: 'S.qml' } }));
ok(base({ kinds: ['desktop-widget'], entryPoints: { desktopWidget: 'W.qml' },
  desktopWidget: { x: 40, y: 40, width: 280, height: 160 } }));
ok(base({ kinds: ['ipc'], entryPoints: { ipc: 'I.qml' } }), 'ipc kind');
ok(base({ kinds: ['theme'], entryPoints: { theme: 'T.qml' } }), 'theme kind');
bad(base({ kinds: ['ipc'], entryPoints: {} }), 'ipc without entry point');
bad(base({ kinds: ['theme'], entryPoints: { theme: '../T.qml' } }), 'unsafe theme entry point');
bad(base({ desktopWidget: { width: 0 } }), 'desktopWidget width');
bad(base({ desktopWidget: { x: '40' } }), 'desktopWidget x type');
bad(base({ desktopWidget: [] }), 'desktopWidget not an object');
ok(base({ id: 'lerp.clock' }), true);                      // reserved namespace is ok for built-ins
ok(base({ keepLoaded: true }), 'keepLoaded true');
ok(base({ keepLoaded: false }), 'keepLoaded false');
bad(base({ keepLoaded: 'yes' }), 'keepLoaded type');
bad(base({ id: 'lerp.clock' }), 'third-party reserved namespace');
bad(base({ schemaVersion: 2 }), 'schema version');
bad(base({ apiVersion: 0 }), 'api version');
ok(base({ apiVersion: 1 }), 'current api version');
// §4.1: a manifest for a newer host API is refused with both versions named.
const newer = validate(base({ apiVersion: 2 }), '', false);
if (newer.ok) { console.error('expected apiVersion 2 to be refused'); process.exit(1); }
const newerText = newer.errors.join(' ');
if (!/\b2\b/.test(newerText) || !/\b1\b/.test(newerText)) {
  console.error('apiVersion diagnostic must name both versions:', newerText); process.exit(1);
}
bad(base({ id: 'weather' }), 'id format');
bad(base({ id: 'Org.Example.Weather' }), 'id case');
bad(base({ version: '1.0' }), 'version format');
bad(base({ kinds: [] }), 'no kinds');
bad(base({ kinds: ['nope'], entryPoints: { nope: 'X.qml' } }), 'unknown kind');
bad(base({ entryPoints: {} }), 'missing entry point');
bad(base({ entryPoints: { barWidget: '../evil.qml' } }), 'path traversal');
bad(base({ entryPoints: { barWidget: '/etc/passwd' } }), 'absolute path');
bad(base({ capabilities: ['root'] }), 'unknown capability');
bad(base({ settings: { schema: [{ key: 'x', type: 'wat' }] } }), 'bad option type');
bad(base({ settings: { schema: [{ key: 'x', type: 'enum' }] } }), 'enum without values');
bad(base({ settings: { schema: [{ key: 'x', type: 'int', min: 10, max: 2 }] } }), 'bad range');
bad(base({ settings: { schema: [{ key: 'x', type: 'bool' }, { key: 'x', type: 'bool' }] } }), 'duplicate key');
// §4.3: values that are neither string nor number go through Number(value);
// null is 0, undefined is not representable.
const level = { settings: { schema: [{ key: 'level', type: 'int' }] } };
if (coerce(level, 'level', null) !== 0) {
  console.error('null must coerce to 0 for a number setting'); process.exit(1);
}
if (coerce(level, 'level', undefined) !== undefined) {
  console.error('undefined must not coerce to a number'); process.exit(1);
}
console.log('manifest: ok');
