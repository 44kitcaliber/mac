const assert = require('assert');
const { execFileSync } = require('child_process');
const fs = require('fs');
const os = require('os');
const path = require('path');
const vm = require('vm');
const { resolveAsset } = require('./_siblings');

const rootDir = path.resolve(__dirname, '..');
const readService = file => fs.readFileSync(resolveAsset(path.join('services', file)), 'utf8');

function extractMethod(source, name) {
  const start = source.indexOf('function ' + name + '(');
  assert(start >= 0, name + ' missing');
  const open = source.indexOf('{', start);
  let depth = 1;
  let end = open + 1;
  while (depth && end < source.length) {
    if (source[end] === '{') depth++;
    else if (source[end] === '}') depth--;
    end++;
  }
  assert.strictEqual(depth, 0, name + ' unbalanced braces');
  return source.slice(start, end);
}

const registrySrc = readService('PluginSettingsRegistry.qml');
const pluginsSrc = readService('Plugins.qml');
const settingsSrc = readService('PluginSettings.qml');

function createRegistryHarness() {
  let created = 0;
  const saved = [];
  const flushed = [];
  const destroyed = [];
  const registry = {
    stores: Object.create(null),
    _refs: Object.create(null),
    _retired: Object.create(null),
    revision: 0,
    storeComponent: {
      createObject(parent, props) {
        created++;
        const id = props.pluginId;
        return {
          pluginId: id,
          defaults: props.defaults,
          dirty: false,
          flush() {
            flushed.push(id);
            if (this.dirty) {
              this.save();
            }
          },
          save() {
            saved.push(id);
            this.dirty = false;
          },
          destroy() {
            destroyed.push(id);
          }
        };
      }
    }
  };

  const sandbox = {
    root: registry,
    get stores() { return registry.stores; },
    set stores(v) { registry.stores = v; },
    storeComponent: registry.storeComponent
  };
  vm.createContext(sandbox);
  vm.runInContext(
    ['get', 'acquire', 'releaseHolder', 'release'].map(n => extractMethod(registrySrc, n)).join('\n'),
    sandbox
  );
  registry.get = sandbox.get;
  registry.acquire = sandbox.acquire;
  registry.releaseHolder = sandbox.releaseHolder;
  registry.release = sandbox.release;
  registry.releaseRemovedStores = (() => {
    const pluginBox = {
      root: { settingsRegistry: registry },
      Object
    };
    vm.createContext(pluginBox);
    vm.runInContext(extractMethod(pluginsSrc, 'releaseRemovedStores'), pluginBox);
    return pluginBox.releaseRemovedStores;
  })();

  return {
    registry,
    get created() { return created; },
    saved,
    flushed,
    destroyed
  };
}

// 1. Object.prototype keys in PluginSettingsRegistry and releaseRemovedStores.
{
  const h = createRegistryHarness();
  const protoKeys = ['toString', 'constructor', 'valueOf', '__proto__'];

  for (const key of protoKeys) {
    assert.strictEqual(h.registry.release(key), false, 'release(' + key + ') should be false before get');
    const store = h.registry.get(key, { flag: true });
    assert(store && store.pluginId === key, 'get(' + key + ') did not create a real store');
    assert.strictEqual(h.registry.get(key), store, 'get(' + key + ') did not return the cached store');
  }
  assert.strictEqual(h.created, protoKeys.length);
  assert.strictEqual(Object.getPrototypeOf(h.registry.stores), null, 'stores should keep null prototype');

  // Keep only toString and __proto__; constructor and valueOf must be released.
  h.registry.releaseRemovedStores([{ id: 'toString' }, { id: '__proto__' }]);
  assert.deepStrictEqual(h.destroyed.slice().sort(), ['constructor', 'valueOf']);
  assert.strictEqual(Object.prototype.hasOwnProperty.call(h.registry.stores, 'toString'), true);
  assert.strictEqual(Object.prototype.hasOwnProperty.call(h.registry.stores, '__proto__'), true);
  assert.strictEqual(Object.prototype.hasOwnProperty.call(h.registry.stores, 'constructor'), false);
  assert.strictEqual(Object.prototype.hasOwnProperty.call(h.registry.stores, 'valueOf'), false);

  assert.strictEqual(h.registry.release('__proto__'), true);
  assert.strictEqual(Object.prototype.hasOwnProperty.call(h.registry.stores, '__proto__'), false);
}

// 2. Holder refcounting, flush on release, retirement & re-add, and revision bumps.
{
  const h = createRegistryHarness();
  const s1 = h.registry.acquire('alpha', { x: 1 });
  assert.strictEqual(h.registry.revision, 1);
  assert.strictEqual(h.registry.acquire('alpha'), s1);
  s1.dirty = true;

  // Removed from scan while 2 holders are still active: flush pending writes,
  // defer destruction, keep store live and revision unchanged.
  h.registry.releaseRemovedStores([]);
  assert.deepStrictEqual(h.flushed, ['alpha']);
  assert.deepStrictEqual(h.saved, ['alpha']);
  assert.deepStrictEqual(h.destroyed, []);
  assert.strictEqual(h.registry.revision, 1);
  assert.strictEqual(h.registry.get('alpha'), s1);

  // Calling get() alone while retired does not un-retire; re-adding via
  // releaseRemovedStores (or acquire) un-retires the store so dropping all
  // holders while still present does not destroy it.
  assert.strictEqual(Object.prototype.hasOwnProperty.call(h.registry._retired, 'alpha'), true);
  h.registry.releaseRemovedStores([{ id: 'alpha' }]);
  assert.strictEqual(Object.prototype.hasOwnProperty.call(h.registry._retired, 'alpha'), false);
  assert.strictEqual(h.registry.releaseHolder('alpha'), true);
  assert.strictEqual(h.registry.releaseHolder('alpha'), true);
  assert.deepStrictEqual(h.destroyed, [], 'live plugin should not destroy store on transient holder drop');

  // Re-acquire and remove again; store stays alive until the last holder drops.
  assert.strictEqual(h.registry.acquire('alpha'), s1);
  s1.dirty = true;
  h.registry.releaseRemovedStores([]);
  assert.deepStrictEqual(h.destroyed, []);
  assert.strictEqual(h.registry.releaseHolder('alpha'), true);
  assert.deepStrictEqual(h.destroyed, ['alpha']);
  assert.strictEqual(h.registry.revision, 2);
  assert.strictEqual(Object.prototype.hasOwnProperty.call(h.registry.stores, 'alpha'), false);

  // Direct release when unheld flushes, destroys, and bumps revision.
  const s2 = h.registry.get('beta', {});
  assert.strictEqual(h.registry.revision, 3);
  s2.dirty = true;
  assert.strictEqual(h.registry.release('beta'), true);
  assert.deepStrictEqual(h.saved, ['alpha', 'alpha', 'beta']);
  assert.deepStrictEqual(h.destroyed, ['alpha', 'beta']);
  assert.strictEqual(h.registry.revision, 4);
}

// 3. PluginSettings.save() and flush() immediately flush running saveTimer / dirty state.
{
  let stopped = 0;
  let active = false;
  const writes = [];
  const state = {
    data: {},
    pending: {},
    pendingReset: false,
    generation: 0,
    active: false,
    saveTimer: {
      running: false,
      restart() { this.running = true; },
      stop() { this.running = false; stopped++; }
    }
  };
  const sandbox = {
    s: state,
    root: {
      activate() { active = true; state.active = true; },
      save: null,
      isDirty: null,
      flush: null
    },
    fileView: { setText(text) { writes.push(text); } }
  };
  sandbox.root.merge = (base, extra) => Object.assign({}, base, extra);
  sandbox.merge = sandbox.root.merge;
  sandbox.activate = sandbox.root.activate;
  vm.createContext(sandbox);
  vm.runInContext(
    ['patch', 'reset', 'isDirty', 'flush', 'save'].map(n => extractMethod(settingsSrc, n)).join('\n'),
    sandbox
  );
  sandbox.root.isDirty = sandbox.isDirty;
  sandbox.root.flush = sandbox.flush;
  sandbox.root.save = sandbox.save;

  // Clean store: flush() must not activate or write.
  sandbox.flush();
  assert.strictEqual(active, false);
  assert.strictEqual(writes.length, 0);

  // Dirty via patch(): flush() saves and stops running saveTimer.
  sandbox.patch({ theme: 'dark' });
  assert.strictEqual(state.saveTimer.running, true);
  sandbox.flush();
  assert.strictEqual(state.saveTimer.running, false);
  assert.strictEqual(stopped, 1);
  assert.strictEqual(writes.length, 1);
  assert.deepStrictEqual(JSON.parse(writes[0]), { theme: 'dark' });
  assert.strictEqual(Object.keys(state.pending).length, 0);

  // Subsequent flush() on now-clean store is a no-op.
  sandbox.flush();
  assert.strictEqual(writes.length, 1);

  // Dirty via reset(): flush() writes {} and clears pendingReset.
  sandbox.reset();
  assert.strictEqual(state.saveTimer.running, true);
  assert.strictEqual(state.pendingReset, true);
  sandbox.flush();
  assert.strictEqual(state.saveTimer.running, false);
  assert.strictEqual(state.pendingReset, false);
  assert.strictEqual(writes.length, 2);
  assert.deepStrictEqual(JSON.parse(writes[1]), {});
}

// 4. Real QML runtime check for PluginSettingsRegistry + PluginContext + PluginSettings.
function findQmlBinary() {
  const candidates = ['qml6', '/usr/lib/qt6/bin/qml6', 'qml', '/usr/lib/qt6/bin/qml'];
  for (const candidate of candidates) {
    try {
      const out = execFileSync(candidate, ['--version'], {
        env: { ...process.env, QT_QPA_PLATFORM: 'offscreen', QT_QUICK_BACKEND: 'software' },
        encoding: 'utf8',
        stdio: ['ignore', 'pipe', 'pipe']
      });
      if (/6\./.test(out)) return candidate;
    } catch (_) {}
  }
  return null;
}

const qmlBin = findQmlBinary();
if (qmlBin) {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'lerp-plugin-lifecycle-'));
  try {
    const servicesDir = path.join(tmp, 'services');
    const qsDir = path.join(tmp, 'stubs', 'Quickshell', 'Io');
    fs.mkdirSync(servicesDir, { recursive: true });
    fs.mkdirSync(qsDir, { recursive: true });
    fs.mkdirSync(path.join(tmp, 'home'), { recursive: true });
    fs.mkdirSync(path.join(tmp, 'xdg-config'), { recursive: true });
    fs.mkdirSync(path.join(tmp, 'xdg-data'), { recursive: true });
    fs.mkdirSync(path.join(tmp, 'xdg-cache'), { recursive: true });

    for (const file of ['PluginSettingsRegistry.qml', 'PluginSettings.qml', 'PluginContext.qml']) {
      fs.copyFileSync(resolveAsset(path.join('services', file)), path.join(servicesDir, file));
    }

    fs.writeFileSync(path.join(servicesDir, 'qmldir'), [
      'singleton Paths 1.0 Paths.qml',
      'singleton Plugins 1.0 Plugins.qml',
      'PluginContext 1.0 PluginContext.qml',
      'PluginSettings 1.0 PluginSettings.qml',
      'PluginSettingsRegistry 1.0 PluginSettingsRegistry.qml'
    ].join('\n') + '\n');

    fs.writeFileSync(path.join(servicesDir, 'Paths.qml'), [
      'pragma Singleton',
      'import QtQuick',
      'QtObject { readonly property string configHome: ' + JSON.stringify(path.join(tmp, 'xdg-config')) + ' }'
    ].join('\n') + '\n');

    const releaseRemovedBody = extractMethod(pluginsSrc, 'releaseRemovedStores');
    fs.writeFileSync(path.join(servicesDir, 'Plugins.qml'), [
      'pragma Singleton',
      'import QtQuick',
      'QtObject {',
      '    id: root',
      '    property PluginSettingsRegistry settingsRegistry: PluginSettingsRegistry {}',
      '    function settingsFor(id, defaults) { return settingsRegistry.get(id, defaults); }',
      '    ' + releaseRemovedBody,
      '    function panelFor(id) { return null; }',
      '    function overlayFor(id) { return null; }',
      '    function menuFor(id) { return null; }',
      '}'
    ].join('\n') + '\n');

    fs.writeFileSync(path.join(tmp, 'stubs', 'Quickshell', 'qmldir'), 'singleton Quickshell 1.0 Quickshell.qml\n');
    fs.writeFileSync(path.join(tmp, 'stubs', 'Quickshell', 'Quickshell.qml'), [
      'pragma Singleton',
      'import QtQuick',
      'QtObject { function execDetached(cmd) {} }'
    ].join('\n') + '\n');
    fs.writeFileSync(path.join(qsDir, 'qmldir'), 'FileView 1.0 FileView.qml\n');
    fs.writeFileSync(path.join(qsDir, 'FileView.qml'), [
      'import QtQuick',
      'QtObject {',
      '    property string path: ""',
      '    property bool printErrors: false',
      '    property bool watchChanges: false',
      '    property var written: []',
      '    signal loaded()',
      '    signal loadFailed(string error)',
      '    signal fileChanged()',
      '    function text() { return "{}"; }',
      '    function setText(value) { written.push(value); }',
      '    function reload() {}',
      '}'
    ].join('\n') + '\n');

    const harnessQml = path.join(tmp, 'lifecycle.qml');
    fs.writeFileSync(harnessQml, [
      'import QtQuick',
      'import "./services" as Services',
      '',
      'Item {',
      '    id: host',
      '    visible: false',
      '    function check(cond, msg) { if (!cond) throw new Error(msg); }',
      '',
      '    Component {',
      '        id: ctxFactory',
      '        Services.PluginContext {}',
      '    }',
      '',
      '    Timer {',
      '        id: verifyLater',
      '        interval: 20',
      '        repeat: false',
      '        property var retiredStore: null',
      '        onTriggered: {',
      '            // After ctx1 destruction completed, the retired store must be gone and destroyed.',
      '            host.check(!Object.prototype.hasOwnProperty.call(Services.Plugins.settingsRegistry.stores, "demo.plugin"),',
      '                "retired store remained after last PluginContext was destroyed");',
      '            Qt.quit();',
      '        }',
      '    }',
      '',
      '    Component.onCompleted: {',
      '        var reg = Services.Plugins.settingsRegistry;',
      '        // Object.prototype keys in QJSEngine',
      '        var protoStore = reg.get("toString", { a: 1 });',
      '        var __protoStore = reg.get("__proto__", { b: 2 });',
      '        host.check(protoStore && protoStore.pluginId === "toString", "QML registry failed for toString");',
      '        host.check(__protoStore && __protoStore.pluginId === "__proto__", "QML registry failed for __proto__");',
      '        Services.Plugins.releaseRemovedStores([]);',
      '        host.check(Object.keys(reg.stores).length === 0, "QML releaseRemovedStores did not drop proto keys");',
      '',
      '        // Live PluginContext acquires hold, flushes pending write on transient removal, and survives re-add.',
      '        var ctx1 = ctxFactory.createObject(host, { pluginId: "demo.plugin" });',
      '        host.check(ctx1.settings !== null, "ctx1.settings missing");',
      '        var firstStore = ctx1.settings;',
      '        ctx1.setSetting("count", 9);',
      '        host.check(firstStore.saveTimer.running === true, "saveTimer should be running after setSetting");',
      '',
      '        Services.Plugins.releaseRemovedStores([]);',
      '        host.check(firstStore.saveTimer.running === false, "release should flush running saveTimer");',
      '        host.check(firstStore.store.written.length === 1 && JSON.parse(firstStore.store.written[0]).count === 9,',
      '            "flush did not write pending setting");',
      '        host.check(ctx1.settings === firstStore, "surviving ctx1 lost its live store during held removal");',
      '        host.check(ctx1.getSetting("count") === 9, "surviving ctx1 could not read setting");',
      '',
      '        // Re-add clears retirement; switching pluginId releases demo.plugin? Wait: re-add keeps it live.',
      '        Services.Plugins.releaseRemovedStores([{ id: "demo.plugin" }]);',
      '        host.check(!Object.prototype.hasOwnProperty.call(reg._retired, "demo.plugin"), "re-add did not clear retirement");',
      '',
      '        // Verify surviving PluginContext re-evaluates settings if its store is explicitly replaced/released.',
      '        var ctx2 = ctxFactory.createObject(host, { pluginId: "other.plugin" });',
      '        var otherStore = ctx2.settings;',
      '        ctx2.pluginId = "";',
      '        host.check(ctx2.settings === null, "clearing pluginId should drop ctx2.settings");',
      '        ctx2.pluginId = "survive.plugin";',
      '        var sA = ctx2.settings;',
      '        reg.releaseHolder("survive.plugin");',
      '        host.check(reg.release("survive.plugin") === true, "unheld store release should succeed");',
      '        host.check(ctx2.settings !== null && ctx2.settings !== sA, "surviving ctx2 retained destroyed store");',
      '        ctx2.destroy();',
      '',
      '        // Retire demo.plugin again and destroy ctx1 -> store must be destroyed once ctx1 tears down.',
      '        Services.Plugins.releaseRemovedStores([]);',
      '        host.check(Object.prototype.hasOwnProperty.call(reg.stores, "demo.plugin"), "store destroyed before ctx1");',
      '        ctx1.destroy();',
      '        verifyLater.start();',
      '    }',
      '}'
    ].join('\n') + '\n');

    const output = execFileSync(qmlBin, ['-I', path.join(tmp, 'stubs'), harnessQml], {
      env: {
        ...process.env,
        HOME: path.join(tmp, 'home'),
        XDG_CONFIG_HOME: path.join(tmp, 'xdg-config'),
        XDG_DATA_HOME: path.join(tmp, 'xdg-data'),
        XDG_CACHE_HOME: path.join(tmp, 'xdg-cache'),
        QT_ASSUME_STDERR_HAS_CONSOLE: '1',
        QT_QPA_PLATFORM: 'offscreen',
        QT_QUICK_BACKEND: 'software',
        QML_IMPORT_PATH: path.join(tmp, 'stubs')
      },
      encoding: 'utf8',
      timeout: 10000
    });
    assert(!/error/i.test(output), 'unexpected QML output: ' + output);
  } finally {
    fs.rmSync(tmp, { recursive: true, force: true });
  }
}

console.log('plugin-settings-lifecycle: ok');
