// Every Dock setting DockStyle.js reads (style* sources, custom* values) is declared on the Dock
// root and copied from the store by Dock.qml applySettings, or the Dock silently ignores it.
const fs = require('fs');
const path = require('path');
const { resolveAsset } = require('./_siblings');
const style = fs.readFileSync(resolveAsset('lib/DockStyle.js'), 'utf8');
const dock = fs.readFileSync(path.join(__dirname, '..', 'Dock.qml'), 'utf8');
const smoke = fs.readFileSync(path.join(__dirname, 'dock-glass-chrome-smoke.qml'), 'utf8');
let bad = 0;
const fail = m => { console.error('dock-style-keys: ' + m); bad++; };
const keys = new Set();
for (const m of style.matchAll(/\bc\.(custom[A-Za-z]+)/g)) keys.add(m[1]);
for (const m of style.matchAll(/:\s*"(style[A-Z][a-z]+)"/g)) keys.add(m[1]);
if (keys.size < 10) fail('found only ' + keys.size + ' keys in DockStyle.js');
const apply = /function applySettings\(o\)\s*\{([\s\S]*?)\n    \}/.exec(dock);
if (!apply) fail('Dock.qml applySettings not found');
for (const k of keys) {
    if (!new RegExp('property\\s+\\w+\\s+' + k + '\\b').test(dock)) fail('Dock.qml lacks property ' + k);
    if (apply && !apply[1].includes('"' + k + '"')) fail('Dock.qml applySettings does not copy ' + k);
    if (k !== 'styleGeometry' && !k.startsWith('customPad') && !new RegExp('property\\s+\\w+\\s+' + k + '\\b').test(smoke))
        fail('dock-glass-chrome-smoke.qml host lacks ' + k);
}
if (bad) process.exit(1);
console.log('dock-style-keys: ok (' + keys.size + ' keys)');
