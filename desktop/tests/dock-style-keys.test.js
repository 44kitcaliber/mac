// Every Dock setting DockStyle.js reads (style* sources, custom* values) is declared on the Dock
// root and copied from the store by Dock.qml applySettings, or the Dock silently ignores it.
const fs = require('fs');
const path = require('path');
const { resolveAsset } = require('./_siblings');
const style = fs.readFileSync(resolveAsset('lib/DockStyle.js'), 'utf8');
const dock = fs.readFileSync(path.join(__dirname, '..', 'Dock.qml'), 'utf8');
let bad = 0;
const fail = m => { console.error('dock-style-keys: ' + m); bad++; };
const keys = new Set();
for (const m of style.matchAll(/\bc\.(custom[A-Za-z]+)/g)) keys.add(m[1]);
for (const m of style.matchAll(/:\s*"(style[A-Z][a-z]+)"/g)) keys.add(m[1]);
if (keys.size < 10) fail('found only ' + keys.size + ' keys in DockStyle.js');
const styleKeysMatch = /readonly property var _styleReadKeys:\s*\[([\s\S]*?)\]/.exec(dock);
if (!styleKeysMatch) fail('Dock.qml _styleReadKeys not found');
for (const k of keys) {
    if (!new RegExp('property\\s+\\w+\\s+' + k + '\\b').test(dock)) fail('Dock.qml lacks property ' + k);
    if (styleKeysMatch && !styleKeysMatch[1].includes('"' + k + '"')) fail('Dock.qml _styleReadKeys does not copy ' + k);
}
if (bad) process.exit(1);
console.log('dock-style-keys: ok (' + keys.size + ' keys)');
