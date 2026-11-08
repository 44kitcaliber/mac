// Component registration: components/ has an explicit qmldir, so a new QML file
// is invisible to `import "."` until it is listed there. Catch that at test time
// instead of at a shell reload.
const fs = require('fs');
const path = require('path');

const root = path.join(__dirname, '..');
const dir = path.join(root, 'components');
const qmldirPath = path.join(dir, 'qmldir');
let bad = 0;
const fail = msg => { console.error(msg); bad++; };

if (!fs.existsSync(qmldirPath)) {
  fail('components/qmldir is missing');
} else {
  const files = new Set(fs.readdirSync(dir).filter(f => f.endsWith('.qml')));
  const listed = new Set();
  for (const line of fs.readFileSync(qmldirPath, 'utf8').split('\n')) {
    const trimmed = line.trim();
    if (!trimmed || trimmed.startsWith('#')) continue;
    const parts = trimmed.split(/\s+/);
    const file = parts[parts.length - 1];
    if (file.endsWith('.qml')) listed.add(file);
  }
  for (const f of files) if (!listed.has(f)) fail('components/qmldir does not list ' + f);
  for (const f of listed) if (!files.has(f)) fail('components/qmldir points at missing ' + f);
}

if (bad) process.exit(1);
console.log('component-qmldir: ok');
