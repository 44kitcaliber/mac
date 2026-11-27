// A required built-in (the notification daemon) cannot be disabled, but a
// stale disabled entry is cleaned up on the next toggle.
const fs = require('fs');
const path = require('path');
const { resolveAsset } = require('./_siblings');
const vm = require('vm');
const root = path.join(__dirname, '..');
const read = p => fs.readFileSync(resolveAsset(p), 'utf8');
function load(file, extra) {
  const code = read(file).replace(/^\.(?:pragma|import)\b.*$/gm, '');
  const sandbox = Object.assign({ console }, extra);
  vm.createContext(sandbox);
  vm.runInContext(code, sandbox);
  return sandbox;
}
const Placement = load('plugins/Placement.js');
const Registry = load('plugins/Registry.js', { Placement });
const Manifest = load('plugins/Manifest.js', { Placement });
const manifest = JSON.parse(read('plugins/builtin/lerp.notifications/manifest.json'));
let bad = 0;
const ok = (cond, msg) => { if (!cond) { console.error(msg); bad++; } };

ok(manifest.required === true, 'notifications manifest is not required');
ok(Manifest.validate(manifest, 'plugins/builtin/lerp.notifications', true).ok,
   'required is not a valid manifest field');
ok(Manifest.validate({ ...manifest, required: 'yes' }, 'x', true).ok === false,
   'non-boolean required was accepted');
const d = { id: manifest.id, builtin: true, error: '', required: true, manifest };
ok(Registry.isEnabled(d, { enabled: [], disabled: [manifest.id] }),
   'a required plugin can be disabled by the state file');
const st = Registry.setEnabledState({ enabled: [], disabled: [manifest.id] }, d, false);
ok(st.disabled.length === 0, 'setEnabledState left a required plugin disabled');

if (bad) process.exit(1);
console.log('plugins-required: ok');
