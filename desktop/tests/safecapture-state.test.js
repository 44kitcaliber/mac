// SafeCapture's recover/dead/heal state machine, plus the header numbers that
// describe it (run: node tests/safecapture-state.test.js).
//
// The runtime pass instantiates the real ui/SafeCapture.qml offscreen against a
// stub Quickshell.Wayland.ScreencopyView, then drives want/hasContent/recover/
// heal/hold/want-null synchronously. It is a state test, not a Wayland test:
// the stub never captures anything.
const fs = require('fs'), os = require('os'), path = require('path'), cp = require('child_process');
const root = path.join(__dirname, '..');
const src = fs.readFileSync(path.join(root, 'ui', 'SafeCapture.qml'), 'utf8');
let bad = 0;
const ok = (cond, msg) => { if (!cond) { console.error('safecapture-state: ' + msg); bad++; } };

// ── the header must state the numbers the code uses ────────────────────────
const maxTries = Number((/readonly property int maxTries:\s*(\d+)/.exec(src) || [])[1]);
ok(maxTries === 3, 'maxTries is not 3, so the header/log text needs revisiting');
const doc = src.split('\n').filter(l => l.trim().startsWith('//'))
  .map(l => l.replace(/^\s*\/\/ ?/, '').trim()).join(' ');
ok(new RegExp('after maxTries \\(' + maxTries + '\\) rebuilds').test(doc),
  'the header rebuild count does not match maxTries (' + maxTries + ')');
ok(/0\.5 s/.test(doc) && /two 250 ms watchdog misses/.test(doc),
  'the header does not name the 0.5 s / two-miss watchdog path');
ok(!/after 8 rebuilds/.test(doc) && !/\(1\.5 s\)/.test(doc),
  'the header still carries the old 8-rebuild / 1.5 s claim');
ok(/interval: 250; repeat: true/.test(src), 'the watchdog is no longer a 250 ms timer');
ok(/missTicks >= 2/.test(src), 'the watchdog no longer rebuilds after two misses');
ok(/if \(\+\+tries > maxTries\)/.test(src), 'recover() no longer gives up past maxTries');
ok(/dead = false; tries = 0; missTicks = 0;/.test(src), 'heal() no longer resets the budget');

// ── the runtime pass ───────────────────────────────────────────────────────
const qml = ['qml6', '/usr/lib/qt6/bin/qml6', 'qml', '/usr/lib/qt6/bin/qml'].find(c => {
  const r = cp.spawnSync(c, ['--version'], { encoding: 'utf8' });
  const v = ((r.stdout || '') + (r.stderr || '')).trim();
  return r.status === 0 && /(?:Runtime|\bqml\w*)\D*6\.\d/.test(v) && !/Runtime 5\./.test(v);
});
if (!qml) {
  console.log('safecapture-state: skipped (no Qt6 Quick runtime)');
  process.exit(bad ? 1 : 0);
}

const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'lerp-safecapture-'));
const write = (rel, text) => {
  const p = path.join(tmp, rel);
  fs.mkdirSync(path.dirname(p), { recursive: true });
  fs.writeFileSync(p, text);
};

fs.symlinkSync(path.join(root, 'ui'), path.join(tmp, 'UI'), 'dir');
write('Quickshell/qmldir', 'module Quickshell\nsingleton Quickshell 1.0 Quickshell.qml\n');
write('Quickshell/Quickshell.qml', `pragma Singleton
import QtQuick
QtObject { function env(name) { return ""; } }
`);
write('Quickshell/Wayland/qmldir', 'module Quickshell.Wayland\nScreencopyView 1.0 ScreencopyView.qml\n');
// Minimal ScreencopyView: the capture state SafeCapture drives. `hasContent` is
// writable here so the test can play the compositor ending a capture.
write('Quickshell/Wayland/ScreencopyView.qml', `import QtQuick
Item {
    property var captureSource: null
    property bool live: false
    property bool hasContent: false
}
`);
write('safecapture-state.qml', `import QtQuick
import UI

Item {
    id: fixture
    width: 120
    height: 120
    property int failures: 0
    function check(cond, name) {
        if (cond) console.log("ok " + name)
        else { console.log("FAIL " + name); failures++ }
    }

    Item { id: fakeWindow }

    SafeCapture { id: cap }

    Component.onCompleted: {
        check(cap.maxTries === 3, "maxTries is 3")
        check(cap.want === null && cap.held === null, "an idle capture holds nothing")
        check(cap.armed === false, "an idle capture is not armed")

        cap.want = fakeWindow
        check(cap.held === fakeWindow, "the first context attaches immediately")
        check(cap.priming === true, "a non-live capture primes its first frame")

        cap.hasContent = true
        check(cap.armed === true, "a capture with a picture is armed")
        check(cap.tries === 0, "a picture resets the rebuild budget")

        cap.hasContent = false
        check(cap.ended === true, "a lost picture marks the capture ended")
        check(cap.tries === 1, "a lost picture counts one rebuild")
        check(cap.reviving === true, "the rebuild waits for the old frame")
        check(cap.armed === false, "a reviving capture is not armed")

        cap.recover(true)
        check(cap.tries === 1, "recover() is refused while the rebuild is in flight")

        cap.reviving = false
        cap.recover(true)
        check(cap.tries === 2, "the second rebuild is counted")
        cap.reviving = false
        cap.recover(true)
        check(cap.tries === 3 && cap.dead === false, "maxTries rebuilds are still allowed")
        cap.reviving = false
        cap.recover(true)
        check(cap.tries === 4 && cap.dead === true, "the capture gives up past maxTries")

        cap.kick()
        check(cap.dead === true && cap.tries === 4, "kick() never revives a dead capture")

        cap.heal()
        check(cap.dead === false && cap.tries === 0, "heal() resets the budget")

        cap.hasContent = true
        check(cap.tries === 0 && cap.ended === false, "a fresh picture clears the ended state")
        cap.hold = true
        cap.hasContent = false
        check(cap.tries === 0, "hold suppresses a rebuild while the size moves")
        cap.hold = false

        cap.want = null
        check(cap.held === fakeWindow, "the source outlives want for graceMs")

        console.log("safecapture-state: " + (failures === 0 ? "ok" : failures + " failed"))
        Qt.exit(failures === 0 ? 0 : 1)
    }
}
`);

const run = cp.spawnSync(qml, ['-I', tmp, path.join(tmp, 'safecapture-state.qml')], {
  encoding: 'utf8', timeout: 20000,
  env: { ...process.env, QT_ASSUME_STDERR_HAS_CONSOLE: '1', QT_QPA_PLATFORM: 'offscreen', QT_QUICK_BACKEND: 'software', QML_IMPORT_PATH: tmp }
});
const out = (run.stdout || '') + (run.stderr || '');
if (!/safecapture-state: ok/.test(out)) console.error('safecapture-state: runner ' + qml + ' said:\n' + out);
const failed = out.split('\n').filter(l => /FAIL /.test(l));
if (failed.length) failed.forEach(l => console.error('safecapture-state: ' + l.trim()));
ok(run.status === 0, 'the offscreen state run exited ' + run.status);
ok(/safecapture-state: ok/.test(out), 'the offscreen state run did not report ok');

fs.rmSync(tmp, { recursive: true, force: true });
if (bad) process.exit(1);
console.log('safecapture-state: ok');
