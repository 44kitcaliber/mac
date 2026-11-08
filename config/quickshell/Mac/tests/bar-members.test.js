// Every `host.X` that BarStrip.qml and BarWindow.qml read must be defined on
// the root of Bar.qml (property, alias, function or signal). An undefined member only
// shows up as a runtime TypeError, so this scan makes it a CI failure instead.
const fs = require('fs'), path = require('path');
const vm = require('node:vm');
const root = path.join(__dirname, '..');
const read = p => fs.readFileSync(path.join(root, p), 'utf8');
const fails = [];

const host = read('Bar.qml');
const declarations = new Set(
  [...host.matchAll(/^ {4}(?:(?:readonly |required |default )?property\s+\S+|function|signal)\s+([A-Za-z_]\w*)(?=\s*[:(]|[ \t]*$)/gm)]
    .map(match => match[1])
);

for (const file of ['components/BarStrip.qml', 'components/BarWindow.qml']) {
  const src = read(file);
  const names = new Set();
  for (const m of src.matchAll(/\bhost\??\.([A-Za-z_]\w*)/g)) names.add(m[1]);
  if (names.size === 0) fails.push(file + ' reads no host members; the scan is not testing anything');
  for (const n of names) {
    if (!declarations.has(n)) fails.push(file + ' reads host.' + n + ', which Bar.qml does not define');
  }
}

// The mixed backplate applies only to light text, using each screen's tone.
const mixed = /^ {4}(function barMixedFor\([^)]*\) \{[\s\S]*?\n {4}\})/m.exec(host);
if (!mixed) {
  fails.push('Bar.barMixedFor is missing');
} else {
  const context = vm.createContext({
    barToneRevision: 0,
    ToneService: { mixedFor: screen => screen === 'mixed-light' || screen === 'mixed-dark' },
    barTextDarkFor: screen => screen === 'mixed-dark'
  });
  vm.runInContext(mixed[1], context);
  for (const [screen, expected] of [['mixed-light', true], ['mixed-dark', false], ['uniform', false]]) {
    if (context.barMixedFor(screen) !== expected)
      fails.push('Bar.barMixedFor chose the wrong plate visibility for ' + screen);
  }
}
if (fails.length) { console.error(fails.join('\n')); process.exit(1); }
console.log('bar-members: ok');
