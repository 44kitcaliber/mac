// Unit tests for the pure capture bookkeeping (run: node tests/capturegate.test.js)
const fs = require('fs'), vm = require('vm'), path = require('path');
const code = fs.readFileSync(path.join(__dirname, '..', 'ui', 'CaptureGate.js'), 'utf8').replace('.pragma library', '');
function load() {
  let now = 1000;
  const sandbox = { Date: { now: () => now }, Math, console };
  vm.createContext(sandbox);
  vm.runInContext(code, sandbox);
  return { api: sandbox, setNow: v => { now = v; } };
}
function eq(a, b, msg) { if (a !== b) { console.error('FAIL', msg, 'got', a, 'want', b); process.exit(1); } }

// contexts are spaced at least SLOT_MS apart
{
  const { api, setNow } = load();
  eq(api.slotDelay(), 0, 'first slot is immediate');
  eq(api.slotDelay(), 35, 'second slot waits SLOT_MS');
  eq(api.slotDelay(), 70, 'third slot two intervals out');
  setNow(5000);
  eq(api.slotDelay(), 0, 'after idle the next slot is immediate');
}
{
  const { api, setNow } = load();
  api.slotDelay();
  setNow(100);
  eq(api.slotDelay(), 35, 'backward clock change preserves the next reservation');
  setNow(170);
  eq(api.slotDelay(), 0, 'reservation expires against the corrected clock');
}
// failure window is time-bounded and capped
{
  const { api, setNow } = load();
  api.noteFail(); setNow(2000); api.noteFail(); setNow(3000); api.noteFail();
  eq(api.recentFails(500), 1, "only the last failure is inside 0.5s");
  eq(api.recentFails(5000), 3, 'all three inside 5s');
  setNow(10000);
  eq(api.recentFails(5000), 0, 'window has passed');
  for (let i = 0; i < 200; i++) { api.noteFail(); }
  eq(api.recentFails(1e9) <= 64, true, 'failure log is capped');
}
{
  const { api, setNow } = load();
  api.noteFail();
  setNow(100);
  api.noteFail();
  eq(api.recentFails(500), 2, 'backward change preserves recent failures');
  setNow(601);
  eq(api.recentFails(500), 0, 'old failures expire against the corrected clock');
}
console.log('capturegate: ok');
