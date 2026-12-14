// lerp-appearance status: a fake hyprctl answers getoption. When any option
// cannot be read the command must exit 1 with an error, not print JSON with
// empty fields.
const fs = require('fs');
const os = require('os');
const path = require('path');
const { spawnSync } = require('child_process');
const { resolveAsset } = require('./_siblings');

const script = resolveAsset('bin/lerp-appearance');
const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'lerp-appearance-'));
let bad = 0;
const fail = m => { console.error(m); bad++; };

// FAIL_OPT names the option whose getoption call fails (empty: none).
fs.writeFileSync(path.join(dir, 'hyprctl'), `#!/bin/sh
[ "$1" = getoption ] || exit 0
[ "$2" = "$FAIL_OPT" ] && exit 1
case "$2" in
  layout:single_window_aspect_ratio) echo '{"vec2":[0,0]}' ;;
  animations:enabled|decoration:blur:enabled|decoration:shadow:enabled) echo '{"bool":true}' ;;
  *) echo '{"int":5}' ;;
esac
`, { mode: 0o755 });

function status(failOpt) {
  return spawnSync(script, ['status'], { encoding: 'utf8',
    env: { ...process.env, PATH: dir + ':' + process.env.PATH, FAIL_OPT: failOpt } });
}

let r = status('');
if (r.status !== 0) fail('status failed with every option readable: ' + r.stderr);
else {
  try { if (JSON.parse(r.stdout).gaps_in !== 5) fail('status JSON wrong: ' + r.stdout); }
  catch (e) { fail('status is not JSON: ' + r.stdout); }
}

for (const opt of ['animations:enabled', 'general:gaps_in', 'layout:single_window_aspect_ratio']) {
  r = status(opt);
  if (r.status !== 1) fail('status exited ' + r.status + ' when ' + opt + ' was unreadable');
  if (r.stdout.trim() !== '') fail('status printed output when ' + opt + ' was unreadable: ' + r.stdout);
}

fs.rmSync(dir, { recursive: true, force: true });
process.exit(bad ? 1 : 0);
