const assert = require('assert');
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const { resolveAsset } = require('./_siblings');
const read = file => fs.readFileSync(resolveAsset(path.join('services', file)), 'utf8');
function method(source, name) {
  const start = source.indexOf('function ' + name + '(');
  assert(start >= 0, name + ' missing');
  const open = source.indexOf('{', start);
  let depth = 1, end = open + 1;
  while (depth && end < source.length) {
    if (source[end] === '{') depth++;
    if (source[end] === '}') depth--;
    end++;
  }
  assert.strictEqual(depth, 0);
  return source.slice(start, end);
}

const registry = read('Plugins.qml');
let creations = 0;
const root = { byId: id => id === 'test.plugin'
  ? { manifest: { settings: { defaults: { count: 1 } } } } : null };
const owner = { stores: {} };
const sandbox = { root, registry: owner, stores: owner.stores, storeComponent: { createObject: (parent, props) => {
  creations++;
  return { ...props, set(key, value) { this[key] = value; } };
} } };
vm.createContext(sandbox);
vm.runInContext(method(read('PluginSettingsRegistry.qml'), 'get'), sandbox);
owner.get = (id, defaults) => {
  sandbox.stores = owner.stores;
  const result = sandbox.get(id, defaults);
  owner.stores = sandbox.stores;
  return result;
};
sandbox.settingsRegistry = owner;
vm.runInContext(method(registry, 'settingsFor') + '\n' + method(registry, 'setSetting'), sandbox);
root.settingsFor = sandbox.settingsFor;
const first = sandbox.settingsFor('test.plugin', { count: 1 });
assert.strictEqual(sandbox.settingsFor('test.plugin', { count: 1 }), first);
assert.strictEqual(creations, 1, 'multiple hosts created multiple writers');
assert.strictEqual(sandbox.setSetting('test.plugin', 'count', 3), true);
assert.strictEqual(first.count, 3);
assert.strictEqual(sandbox.setSetting('missing.plugin', 'count', 3), false);

const store = read('PluginSettings.qml');
const state = { data: { a: 1 }, pending: {}, pendingReset: false, generation: 0,
  saveTimer: { restart() {} } };
const storeSandbox = { root: { activate() {} }, s: state, saveTimer: state.saveTimer };
vm.createContext(storeSandbox);
vm.runInContext(['merge', 'patch', 'reset'].map(name => method(store, name)).join('\n'), storeSandbox);
state.merge = storeSandbox.merge;
storeSandbox.patch({ b: 2 });
assert.strictEqual(state.pending.b, 2);
const merged = storeSandbox.merge({ a: 4, c: 5 }, state.pending);
assert.strictEqual(merged.a, 4);
assert.strictEqual(merged.b, 2);
storeSandbox.reset();
assert.strictEqual(state.pendingReset, true);
assert.strictEqual(Object.keys(state.pending).length, 0);
console.log('plugin-settings-owner: ok');
