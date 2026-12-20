// Dock folder stack order: pure rules from components/DockStackSort.js, run
// against real `stat` output for a scratch folder. No QML runtime needed.
const fs = require('fs');
const os = require('os');
const path = require('path');
const { spawnSync } = require('child_process');
const S = require('../components/DockStackSort.js');

let bad = 0;
const fail = msg => { console.error('dock-stack-sort: ' + msg); bad++; };
const eq = (actual, expected, msg) => {
  const a = JSON.stringify(actual), e = JSON.stringify(expected);
  if (a !== e) fail(msg + '\n  expected ' + e + '\n  got      ' + a);
};
const names = list => list.map(e => e.name);

const line = (type, birth, mtime, name) => [type, birth, mtime, '/d/' + name].join('\t');
const text = [
  line('regular file', 300, 900, 'b.txt'),
  line('regular file', 500, 100, 'a10.png'),
  line('directory', 100, 800, 'Zips'),
  line('regular file', 0, 700, 'a2.PNG'),
  line('regular file', 400, 400, '.hidden'),
  line('regular file', 200, 200, 'c.pdf'),
  line('regular file', 600, 600, 'big.iso.crdownload'),
  line('regular file', 600, 600, 'movie.mkv.part'),
  line('directory', 600, 600, 'build.tmp'),
  ''
].join('\n');
const entries = S.parse(text);

eq(names(entries), ['b.txt', 'a10.png', 'Zips', 'a2.PNG', 'c.pdf', 'build.tmp'],
   'parse keeps visible entries in input order and skips unfinished downloads');
eq(entries.map(e => e.isDir), [false, false, true, false, false, true], 'parse tags folders');
eq(entries[3].birth, 700, 'no birth time (%W 0) falls back to mtime');

const plain = entries.filter(e => e.name !== 'build.tmp');
eq(names(S.sorted(plain, 'dateAdded')), ['a2.PNG', 'a10.png', 'b.txt', 'c.pdf', 'Zips'], 'Date Added: newest birth first');
eq(names(S.sorted(plain, 'dateCreated')), ['a2.PNG', 'a10.png', 'b.txt', 'c.pdf', 'Zips'], 'Date Created: newest birth first');
eq(names(S.sorted(plain, 'dateModified')), ['b.txt', 'Zips', 'a2.PNG', 'c.pdf', 'a10.png'], 'Date Modified: newest mtime first');
eq(names(S.sorted(plain, 'name')), ['a2.PNG', 'a10.png', 'b.txt', 'c.pdf', 'Zips'], 'Name: natural, case-insensitive');
eq(names(S.sorted(plain, 'kind')), ['Zips', 'c.pdf', 'a2.PNG', 'a10.png', 'b.txt'], 'Kind: folders, then by extension');

const many = [];
for (let i = 0; i < 260; i++) many.push(line('regular file', i, i, 'f' + i));
eq(S.sorted(S.parse(many.join('\n')), 'dateAdded').length, S.LIMIT, 'the stack builds at most LIMIT entries');
eq(S.sorted(S.parse(many.join('\n')), 'dateAdded', 5).map(e => e.name), ['f259', 'f258', 'f257', 'f256', 'f255'], 'a caller limit cuts the list');
eq(S.LIMIT >= 25, true, 'the 24-file Downloads Grid (25 cells) is never cut');
eq(S.sorted(S.parse(many.join('\n')), 'dateAdded')[0].name, 'f259', 'the newest item leads the stack');

eq(S.modeOf(undefined, '/d'), 'dateAdded', 'default is Date Added');
eq(S.modeOf({ '/d': 'kind' }, '/d'), 'kind', 'per-folder mode is read');
eq(S.modeOf({ '/d': 'bogus' }, '/d'), 'dateAdded', 'unknown mode falls back to the default');
eq(S.MODES.every(m => typeof S.LABELS[m] === 'string'), true, 'every mode has a menu label');
eq(S.VIEWS, ['auto', 'fan', 'grid', 'list'], 'View content as: Automatic, Fan, Grid, List');
eq(S.viewOf(undefined, '/d'), 'auto', 'default view is Automatic');
eq(S.viewOf({ '/d': 'grid' }, '/d'), 'grid', 'per-folder view is read');
eq(S.viewOf({ '/d': 'stack' }, '/d'), 'auto', 'unknown view falls back to Automatic');
eq(S.VIEWS.every(v => typeof S.VIEW_LABELS[v] === 'string'), true, 'every view has a menu label');

// The listing command Dock.qml runs must parse: names with spaces and tabs, and an empty folder.
const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'dock-stack-sort-'));
try {
  fs.writeFileSync(path.join(dir, 'old file.txt'), 'x');
  fs.utimesSync(path.join(dir, 'old file.txt'), 1000, 1000);
  fs.writeFileSync(path.join(dir, 'new\tpic.png'), 'x');
  fs.mkdirSync(path.join(dir, 'sub'));
  fs.writeFileSync(path.join(dir, '.dot'), 'x');
  const dock = fs.readFileSync(path.join(__dirname, '..', 'components', 'dock', 'DockFolderStore.qml'), 'utf8');
  const m = /readonly property string stackListScript: ('(?:[^'\\]|\\.)*')/.exec(dock);
  if (!m) throw new Error('DockFolderStore.qml stack listing script not found');
  const script = new Function('return ' + m[1])();
  const run = d => spawnSync('sh', ['-c', script, 'sh', d], { encoding: 'utf8' });
  const got = S.parse(run(dir).stdout);
  eq(names(S.sorted(got, 'name')), ['new\tpic.png', 'old file.txt', 'sub'], 'stat output parses');
  eq(got.find(e => e.name === 'sub').isDir, true, 'stat reports the folder');
  eq(S.sorted(got, 'dateModified').pop().name, 'old file.txt', 'old mtime sorts last');
  const empty = path.join(dir, 'sub');
  const r = run(empty);
  eq([r.status, r.stdout], [0, ''], 'an empty folder lists nothing and succeeds');
} finally {
  fs.rmSync(dir, { recursive: true, force: true });
}

if (bad) { console.error('dock-stack-sort: ' + bad + ' failure(s)'); process.exit(1); }
console.log('dock-stack-sort: ok');
