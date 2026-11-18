// Table test for the LerpLock lock-state rules (LockState.js). The rows
// follow the "no false busy" table: request flag, ms since request, secured,
// ever secured, and the state and sentinel each row must give.
const fs = require('fs');
const path = require('path');
const vm = require('vm');

const shellRoot = path.join(__dirname, '..');
const lockRoot = path.join(shellRoot, '..', 'LerpLock');
const read = p => fs.readFileSync(p, 'utf8');

let bad = 0;
const ok = (cond, msg) => { if (!cond) { console.error(msg); bad++; } };

function loadLibrary(file, sandbox = {}) {
  const src = read(file).replace(/^\.(?:pragma|import)\b.*$/gm, '');
  vm.createContext(sandbox);
  vm.runInContext(src, sandbox);
  return sandbox;
}

const lock = loadLibrary(path.join(lockRoot, 'LockState.js'));
const shell = read(path.join(lockRoot, 'shell.qml'));

ok(lock.graceMs === 3000, 'the grace period is not 3000 ms');

// [label, requested, elapsedMs, secured, everSecured, state, sentinel]
const rows = [
  ['daemon, nothing asked', false, 0, false, false, 'ready', false],
  ['requested, waiting', true, 0, false, false, 'busy', true],
  ['requested, waiting at 2.9 s', true, 2900, false, false, 'busy', true],
  ['request denied at 3.0 s', true, 3000, false, false, 'ready', false],
  ['request denied at 3.1 s', true, 3100, false, false, 'ready', false],
  ['locked', true, 5000, true, true, 'busy', true],
  ['granted while waiting', true, 1000, true, false, 'busy', true],
  ['unlock animation', true, 900, true, true, 'busy', true],
  ['unlocked, quitting', false, 0, false, true, 'stopping', false],
  ['lost lock', true, 1000, false, true, 'stopping', true],
  ['late grant after denial (re-armed)', true, 0, true, true, 'busy', true],
  ['stale grant while not requested', false, 0, true, false, 'ready', false],
];

for (const [label, requested, elapsed, secured, ever, state, sentinel] of rows) {
  const got = lock.stateName(requested, elapsed, secured, ever);
  ok(got === state, label + ': state is ' + got + ', want ' + state);
  const owed = lock.sentinelOwed(requested, elapsed, secured, ever);
  ok(owed === sentinel, label + ': sentinel is ' + owed + ', want ' + sentinel);
}

// Busy is only reported while waiting (first 3 s), while locked, or during unlock.
for (let t = 0; t <= 6000; t += 100) {
  const s = lock.stateName(true, t, false, false);
  ok((s === 'busy') === (t < 3000), 'waiting state at ' + t + ' ms is ' + s);
}

// Lock requests are only accepted in "ready", so a second request never resets grace.
ok(lock.stateName(true, 2000, false, false) === 'busy', 'a waiting request is not busy');

// D1 test case (c): a grant at 1 s keeps the state busy for the whole time.
for (const t of [0, 500, 1000, 2000, 2999, 3000, 10000]) {
  ok(lock.stateName(true, t, t >= 1000, t >= 1000) === 'busy', 'granted at 1 s is not busy at ' + t);
}

// D1 test case (b): a new request at 10 s is busy until 13 s, then ready again.
ok(lock.stateName(true, 0, false, false) === 'busy', 'retry request is not busy at once');
ok(lock.stateName(true, 2999, false, false) === 'busy', 'retry request ends early');
ok(lock.stateName(true, 3000, false, false) === 'ready', 'retry request is not ready after 3 s');

// D1 test case (d): a late grant after denial is busy and owes the sentinel.
ok(lock.stateName(true, 100, true, true) === 'busy', 'late grant is not busy');
ok(lock.sentinelOwed(true, 100, true, true) === true, 'late grant does not owe the sentinel');

// The shell must use this library for the state and the sentinel decision.
ok(/import "LockState\.js" as LockState/.test(shell), 'shell.qml does not import LockState.js');
ok(/LockState\.stateName\(/.test(shell), 'shell.qml does not use LockState.stateName');
ok(/LockState\.sentinelOwed\(/.test(shell), 'shell.qml does not use LockState.sentinelOwed');

if (bad) process.exit(1);
console.log('lock-state: ok');
