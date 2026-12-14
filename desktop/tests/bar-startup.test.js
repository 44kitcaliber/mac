// The bar's one-time startup must only call things that exist. A leftover
// call from a refactor throws inside Component.onCompleted and silently skips
// every line after it (wifi, keyboard layout, connections, notifications).
const fs = require('fs'), path = require('path');
const { resolveAsset } = require('./_siblings');
const root = path.join(__dirname, '..');
const read = f => fs.readFileSync(resolveAsset(f), 'utf8');
const fails = [];
const need = (ok, msg) => { if (!ok) fails.push(msg); };

const bar = read('Bar.qml');
const glass = read('components/BarGlass.qml');
const kb = read('services/KeyboardLayoutService.qml');

const start = bar.indexOf('Component.onCompleted:');
need(start >= 0, 'Bar has no Component.onCompleted block');
const block = start >= 0 ? bar.slice(start, bar.indexOf('\n    }', start)) : '';

// Any bare name followed by ( in that block must be declared as a function in
// Bar, be reached through an object, or be a language/keyword helper.
const declared = new Set([...bar.matchAll(/\bfunction\s+([A-Za-z_$][\w$]*)\s*\(/g)].map(m => m[1]));
const skip = new Set(['Qt', 'if', 'for', 'while', 'return', 'execDetached']);
for (const m of block.matchAll(/(^|[^\w.$])([A-Za-z_$][\w$]*)\s*\(/g)) {
    const call = m[2];
    if (skip.has(call) || declared.has(call)) continue;
    fails.push('Bar Component.onCompleted calls undefined ' + call + '()');
}

need(block.includes('KeyboardLayoutService.refresh()'), 'Bar does not refresh the keyboard layout service at startup');
need(kb.includes('function refresh()'), 'KeyboardLayoutService has no refresh()');
need(/Component\.onCompleted:\s*accentTimer\.start\(\)/.test(glass) &&
     /ColorQuantizer\s*\{/.test(glass),
    'BarGlass does not start its native wallpaper colour sampler');
need(!bar.includes('accentTimer'), 'Bar references a timer that belongs to BarGlass');

if (fails.length) { console.error('bar-startup: ' + fails.join('; ')); process.exit(1); }
console.log('bar-startup: ok');
