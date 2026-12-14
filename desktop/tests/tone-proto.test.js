const fs = require('fs');
const path = require('path');
const { resolveAsset } = require('./_siblings');
const T = require(resolveAsset('components/ToneMap.js'));

const root = path.join(__dirname, '..');
const svc = fs.readFileSync(resolveAsset('services/ToneService.qml'), 'utf8');

let bad = 0;
const ok = (cond, msg) => { if (!cond) { console.error(msg); bad++; } };
const eq = (a, b, msg) => {
    const ja = JSON.stringify(a);
    const jb = JSON.stringify(b);
    if (ja !== jb) {
        console.error(msg + ' (expected ' + jb + ', got ' + ja + ')');
        bad++;
    }
};

// Extract ToneService.uniqueNames and run it with an injected sampling value.
const uniqueNamesSrc = (svc.match(/function uniqueNames\(names\)[\s\S]*?\n    \}/) || [''])[0];
ok(uniqueNamesSrc.length > 0, 'ToneService lost uniqueNames()');

function callUnique(names, sampling) {
    return new Function('names', 'sampling', uniqueNamesSrc + '\nreturn uniqueNames(names);')(names, sampling);
}

// Prototype-colliding names, duplicates, and empty names in uniqueNames.
const protoNames = ['toString', 'constructor', 'valueOf', '__proto__', 'eDP-1'];
eq(
    callUnique(['', 'toString', 'constructor', 'toString', 'valueOf', '', '__proto__', 'eDP-1', '__proto__', 'eDP-1', 'valueOf', 'constructor'], ''),
    protoNames,
    'uniqueNames dropped or duplicated prototype-colliding or empty names'
);
eq(
    callUnique(['', null, undefined, ''], ''),
    [],
    'uniqueNames kept empty names'
);
eq(
    callUnique(['toString', '__proto__', 'eDP-1', 'constructor', 'valueOf'], '__proto__'),
    ['toString', 'eDP-1', 'constructor', 'valueOf'],
    'uniqueNames did not drop the currently sampling __proto__ screen'
);
eq(
    callUnique(['toString', 'eDP-1'], 'toString'),
    ['eDP-1'],
    'uniqueNames did not drop the currently sampling toString screen'
);

// Prototype-colliding names in ToneMap.record and ToneMap.prune.
let map = {};
map = T.record(map, '', 0.96, 0.01, 100, true);
ok(Object.keys(map).length === 0, 'record accepted an empty screen name');

for (let i = 0; i < protoNames.length; i++) {
    map = T.record(map, protoNames[i], 0.96, 0.01, 100 + i, true);
}
map = T.record(map, 'HDMI-1', 0.02, 0.01, 200, true);

for (const name of protoNames) {
    ok(T.toneFor(map, name) === 1, 'record/toneFor lost key ' + name);
}
ok(T.toneFor(map, 'HDMI-1') === -1, 'record/toneFor lost key HDMI-1');

// Keeping all proto names (with duplicates and empty strings) drops HDMI-1 only.
const keptAll = T.prune(map, ['', 'toString', 'constructor', 'valueOf', '__proto__', 'eDP-1', 'toString', ''], 16);
for (const name of protoNames) {
    ok(T.toneFor(keptAll, name) === 1, 'prune dropped kept key ' + name);
}
ok(T.toneFor(keptAll, 'HDMI-1') === 0, 'prune failed to drop unlisted HDMI-1');
ok(!Object.prototype.hasOwnProperty.call(keptAll, ''), 'prune kept empty name');

// Keeping only eDP-1 must drop every prototype-colliding name.
const onlyEdp = T.prune(map, ['eDP-1'], 16);
eq(Object.keys(onlyEdp), ['eDP-1'], 'prune retained unlisted prototype-colliding keys');
for (const name of ['toString', 'constructor', 'valueOf', '__proto__', 'HDMI-1']) {
    ok(T.toneFor(onlyEdp, name) === 0, 'prune did not drop unlisted key ' + name);
}

// Keeping only __proto__ must preserve __proto__ as an own property and drop others.
const onlyProto = T.prune(map, ['__proto__'], 16);
eq(Object.keys(onlyProto), ['__proto__'], 'prune lost __proto__ key');
ok(T.toneFor(onlyProto, '__proto__') === 1, 'prune lost __proto__ tone entry');
ok(T.toneFor(onlyProto, 'eDP-1') === 0, 'prune did not drop unlisted eDP-1');

// Empty keepNames drops everything, including prototype-colliding names.
const keptNone = T.prune(map, [], 16);
eq(Object.keys(keptNone), [], 'prune with empty keepNames retained keys');

if (bad) { console.error('tone-proto: ' + bad + ' failure(s)'); process.exit(1); }
console.log('tone-proto: ok');
