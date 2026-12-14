// Unit tests for ui/SettingsSig.js (run: node tests/settings-sig.test.js).
// The debounced writer must see a change when an object-valued setting changes;
// String({...}) is always "[object Object]", so appUsage used to be lost.
const fs = require('fs'), vm = require('vm');
const { resolveAsset } = require('./_siblings');
const code = fs.readFileSync(resolveAsset('ui/SettingsSig.js'), 'utf8')
  .replace('.pragma library', '');

function load() {
  const sandbox = {};
  vm.createContext(sandbox);
  vm.runInContext(code, sandbox);
  return sandbox;
}
function ok(value, message) { if (!value) { console.error('FAIL', message); process.exit(1); } }
const api = load();

ok(api.sig(['a'], () => 1) === '1', 'numbers keep a stable signature');
ok(api.sig(['a'], () => true) === 'true', 'booleans keep a stable signature');
ok(api.sig(['a'], () => 'x') === '"x"', 'strings are quoted so boundaries are explicit');
ok(api.sig(['a'], () => undefined) === 'undefined', 'undefined does not throw');

// The regression: two different usage maps must not collapse to one signature.
const usage1 = api.sig(['appUsage'], () => ({ 'org.example.App': 1 }));
const usage2 = api.sig(['appUsage'], () => ({ 'org.example.App': 2 }));
ok(usage1 !== usage2, 'object-valued settings change the signature');

// Arrays are structural too: one entry containing a comma is not two entries.
const one = api.sig(['barWidgets'], () => ['a,b']);
const two = api.sig(['barWidgets'], () => ['a', 'b']);
ok(one !== two, 'array entries cannot collide through commas');

// Order is part of a list signature (widget order is user-visible).
ok(api.sig(['barWidgets'], () => ['a', 'b']) !== api.sig(['barWidgets'], () => ['b', 'a']),
   'array order is part of the signature');

// Separator between fields is unambiguous for scalar values.
ok(api.sig(['a', 'b'], k => k === 'a' ? 'x|y' : 'z') !== api.sig(['a', 'b'], k => k === 'a' ? 'x' : 'y|z'),
   'field boundaries are not ambiguous');

const baseline = api.snapshot(['a', 'b'], k => k === 'a' ? 1 : 2);
const delta = api.changed(['a', 'b'], k => k === 'a' ? 3 : 2, baseline);
ok(Object.keys(delta).length === 1 && delta.a === 3 && delta.b === undefined,
   'local write must not overwrite an unrelated store key');
console.log('settings-sig: ok');
