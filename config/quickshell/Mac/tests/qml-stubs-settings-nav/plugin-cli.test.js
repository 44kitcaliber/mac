// Pure VM harness for Settings/PluginCli.js (B5 / §7.3).
//
// The module is loaded in a bare VM after removing the .pragma library line.
// No Qt, Quickshell, Node or filesystem globals are supplied, so an accidental
// dependency fails here. The test only checks exported behaviour.
const fs = require('fs');
const vm = require('vm');

const file = process.argv[2];
if (!file) {
    console.error('plugin-cli-store: missing PluginCli.js path');
    process.exit(2);
}

let bad = 0;
let checks = 0;
function ok(cond, msg) {
    checks++;
    if (!cond) {
        console.error('plugin-cli-store: FAIL ' + msg);
        bad++;
    }
}
function eq(actual, expected, msg) {
    ok(JSON.stringify(actual) === JSON.stringify(expected),
        msg + ' | expected ' + JSON.stringify(expected) + ' | got ' + JSON.stringify(actual));
}

const source = fs.readFileSync(file, 'utf8')
    .split('\n')
    .filter(line => !/^\s*\.pragma\b/.test(line))
    .join('\n');

const sandbox = {};
vm.createContext(sandbox);
try {
    vm.runInContext(source, sandbox, { filename: file });
} catch (e) {
    console.error('plugin-cli-store: FAIL module is not loadable without Qt/Node globals: ' + e.message);
    process.exit(1);
}

for (const name of ['toolPath', 'listCommand', 'removeArgs', 'updateArgs', 'command',
    'isManageable', 'canUpdate', 'canRemove', 'parseList']) {
    ok(typeof sandbox[name] === 'function', 'missing export ' + name);
}
if (bad) process.exit(1);

const {
    toolPath, listCommand, removeArgs, updateArgs, command,
    isManageable, canUpdate, canRemove, parseList
} = sandbox;

// --- path matrix ---------------------------------------------------------
eq(toolPath('/cfg', { LERP_CORE_DIR: '/core', XDG_BIN_HOME: '/b', HOME: '/h' }), '/core/bin/lerp-plugin', 'LERP_CORE_DIR wins');
eq(toolPath('/cfg', {}), '/cfg/quickshell/Mac/bin/lerp-plugin', 'explicit configHome fallback');
eq(toolPath('', { XDG_CONFIG_HOME: '/xdg' }), '/xdg/quickshell/Mac/bin/lerp-plugin', 'XDG_CONFIG_HOME fallback');
eq(toolPath(null, { HOME: '/tmp/lerp-u' }), '/tmp/lerp-u/.local/bin/lerp-plugin', 'HOME/.local/bin fallback');
eq(toolPath('', {}), 'lerp-plugin', 'bare PATH fallback');
eq(toolPath('', { HOME: '', XDG_CONFIG_HOME: '', XDG_BIN_HOME: '/bins' }), '/bins/lerp-plugin', 'XDG_BIN_HOME');
eq(toolPath('', { HOME: '/h', XDG_BIN_HOME: '/b' }), '/b/lerp-plugin', 'XDG_BIN_HOME wins over HOME');
eq(toolPath(null, null), 'lerp-plugin', 'missing env behaves as empty');
eq(toolPath(undefined, undefined), 'lerp-plugin', 'undefined inputs fall back');
eq(toolPath('/cfg/', {}), '/cfg//quickshell/Mac/bin/lerp-plugin', 'trailing slash is not normalised');
eq(toolPath('  ', {}), '  /quickshell/Mac/bin/lerp-plugin', 'whitespace is not trimmed');
eq(toolPath('', { XDG_CONFIG_HOME: '', HOME: '/h' }), '/h/.local/bin/lerp-plugin', 'empty XDG_CONFIG_HOME falls back to HOME/.local/bin');
eq(toolPath('/cfg', { XDG_CONFIG_HOME: '/xdg', HOME: '/h' }), '/h/.local/bin/lerp-plugin', 'HOME/.local/bin beats configHome');
eq(toolPath('', { HOME: '', XDG_CONFIG_HOME: '', XDG_BIN_HOME: '' }), 'lerp-plugin', 'all empty roots use the bare name');
eq(toolPath('', { XDG_BIN_HOME: '/bins/' }), '/bins//lerp-plugin', 'XDG_BIN_HOME trailing slash is not normalised');

// --- command arrays ------------------------------------------------------
eq(listCommand('/tool'), ['/tool', 'list', '--json'], 'listCommand argv');
eq(removeArgs('a.b'), ['remove', 'a.b'], 'removeArgs argv');
eq(updateArgs('a.b'), ['update', 'a.b'], 'updateArgs argv');
const objId = { id: 'x.y' };
const removed = removeArgs(objId);
ok(removed[1] === objId, 'removeArgs passes a non-string id unchanged');
const updated = updateArgs(objId);
ok(updated[1] === objId, 'updateArgs passes a non-string id unchanged');
eq(command('/t', ['remove', 'a.b']), ['/t', 'remove', 'a.b'], 'command prefixes the tool');
eq(command('/t', null), ['/t'], 'command accepts null args');
eq(command('/t', undefined), ['/t'], 'command accepts undefined args');
eq(command('/t', 'abc'), ['/t', 'abc'], 'command does not split a string arg');
const one = { a: 1 };
eq(command('/t', one), ['/t', one], 'command does not split an object arg');
const args = ['x', 'y'];
const combined = command('/t', args);
eq(combined, ['/t', 'x', 'y'], 'command copies array args');
ok(combined !== args, 'command returns a fresh array');
eq(args, ['x', 'y'], 'command does not mutate args');

// --- id corpus -----------------------------------------------------------
const ids = [];
function manage(id) {
    return isManageable({ id: id });
}
for (const id of ['org.example.plugin', 'a.b', 'a1.b-2', 'org.example-x.y', 'a.-',
    'a.-b.c', 'a.' + 'b'.repeat(300), 'a.b-c-d', '0.0']) {
    ok(manage(id), 'accepts id ' + JSON.stringify(id));
}
for (const id of ['lerp.clock', 'lerp.fake', 'lerp.', 'lerp.x', 'lerp.x.y', 'Lerp.clock',
    'lerp_x.y', 'lerp-x.y', 'org.Example', 'org_example', 'org..example', '.org.example',
    'org.example.', 'org/example', 'org example', 'org\\example', '../escape', '..', 'a',
    'a..b', 'a.b.', '.a.b', 'a:b', 'a.b\nc', 'a.B', 'A.b', 'a.b c', '-a.b']) {
    ok(!manage(id), 'rejects id ' + JSON.stringify(id));
}
ok(manage('lerp-x.y') === false, 'lerp-x.y is not reserved, but the grammar still rejects it');
ok(!manage('lerp.clock'), 'lerp.* is reserved');
ok(!manage('lerp.clock.x'), 'a longer lerp.* id is reserved');
ok(!manage('lerp.'), 'lerp. is rejected by grammar and reservation');

// --- row guards ----------------------------------------------------------
const good = { id: 'org.example.ok', git: true, error: '', builtin: false, required: false };
ok(isManageable(good), 'a plain valid row is manageable');
for (const row of [null, undefined, 0, '', 'x', [], [good], function () {}]) {
    ok(!isManageable(row), 'non-object row is not manageable: ' + String(row));
}
ok(!isManageable({ id: 'org.example.ok', builtin: true }), 'builtin true is not manageable');
ok(!isManageable({ id: 'org.example.ok', required: true }), 'required true is not manageable');
ok(isManageable({ id: 'org.example.ok', builtin: 1 }), 'truthy non-true builtin does not exclude');
ok(isManageable({ id: 'org.example.ok', required: 'yes' }), 'truthy non-true required does not exclude');
ok(!isManageable({ id: 42 }), 'non-string id is not manageable');
ok(!isManageable({ id: 'org.example.ok', builtin: true, required: true }), 'both flags exclude');
ok(!isManageable({ id: 'lerp.clock' }), 'reserved id is not manageable');

ok(canUpdate(good, false), 'a clean git plugin can update');
ok(!canUpdate(good, true), 'busy true blocks update');
ok(canUpdate(good, 1), 'truthy non-true busy does not block update');
ok(canUpdate(good, 'yes'), 'truthy string busy does not block update');
ok(!canUpdate({ id: 'org.example.ok', git: false, error: '' }, false), 'git false blocks update');
ok(!canUpdate({ id: 'org.example.ok', error: '' }, false), 'missing git blocks update');
ok(!canUpdate({ id: 'org.example.ok', git: 1, error: '' }, false), 'truthy non-true git blocks update');
ok(!canUpdate({ id: 'org.example.ok', git: true }, false), 'missing error blocks update');
ok(!canUpdate({ id: 'org.example.ok', git: true, error: 'broken' }, false), 'non-empty error blocks update');
ok(!canUpdate({ id: 'lerp.clock', git: true, error: '' }, false), 'reserved id cannot update');
ok(!canUpdate({ id: 'org.example.ok', git: true, error: '', builtin: true }, false), 'builtin cannot update');

ok(canRemove(good, false), 'a clean manageable plugin can remove');
ok(!canRemove(good, true), 'busy true blocks remove');
ok(canRemove(good, 1), 'truthy non-true busy does not block remove');
ok(canRemove({ id: 'org.example.ok', git: false, error: 'broken' }, false), 'broken manifest remains removable');
ok(canRemove({ id: 'org.example.ok' }, false), 'git state is irrelevant to remove');
ok(!canRemove({ id: 'org.example.ok', builtin: true }, false), 'builtin cannot be removed');
ok(!canRemove({ id: 'lerp.clock' }, false), 'reserved id cannot be removed');

// --- parseList -----------------------------------------------------------
function failure(text, label) {
    const result = parseList(text);
    eq(result, { ok: false, rows: [] }, label);
}
failure(null, 'null text is a parse failure');
failure(undefined, 'undefined text is a parse failure');
failure('', 'empty text is a parse failure');
failure('   ', 'whitespace text is a parse failure');
failure('not json', 'malformed JSON is a parse failure');
failure('[] trailing', 'trailing garbage is a parse failure');
failure('{}', 'object top level is a parse failure');
failure('null', 'null top level is a parse failure');
failure('"x"', 'string top level is a parse failure');
failure('42', 'number top level is a parse failure');
failure('true', 'boolean top level is a parse failure');
eq(parseList('[]'), { ok: true, rows: [] }, 'empty array is a successful empty list');
eq(parseList('[[1,2]]'), { ok: true, rows: [] }, 'a nested array element is filtered, not a list failure');
eq(parseList('[null, 3, "x", {}, {"id":42}, {"id":"lerp.x"}]'), { ok: true, rows: [] },
    'an all-filtered array is a successful empty list');

const ordered = JSON.stringify([
    { id: 'b.second', name: 'Second' },
    { id: 'a.first', name: 'First', enabled: true, git: true, error: '', version: '1.2', rev: 'abc' },
    { id: 'b.second', name: 'Duplicate' },
    { id: 'lerp.builtin', name: 'No' },
    { id: 'bad', name: 'No' }
]);
const parsed = parseList(ordered);
ok(parsed.ok === true, 'a mixed valid list is successful');
eq(parsed.rows.length, 3, 'invalid rows are filtered, duplicates are kept');
eq(parsed.rows.map(r => r.id), ['b.second', 'a.first', 'b.second'], 'order is preserved');
eq(Object.keys(parsed.rows[0]).sort(),
    ['enabled', 'error', 'git', 'id', 'name', 'rev', 'version'], 'row field set is exactly seven fields');
eq(parsed.rows[0].name, 'Second', 'name is preserved');
eq(parsed.rows[0].version, '', 'missing version falls back to empty');
eq(parsed.rows[0].enabled, false, 'missing enabled is false');
eq(parsed.rows[0].git, false, 'missing git is false');
eq(parsed.rows[0].error, '', 'missing error falls back to empty');
eq(parsed.rows[0].rev, '', 'missing rev falls back to empty');
eq(parsed.rows[1].enabled, true, 'enabled true is preserved');
eq(parsed.rows[1].git, true, 'git true is preserved');
eq(parsed.rows[1].version, '1.2', 'version is preserved');
eq(parsed.rows[1].rev, 'abc', 'rev is preserved');

const normalized = parseList(JSON.stringify([
    { id: 'a.one', name: '', version: 7, enabled: 1, error: 9, git: 'yes', rev: 4, builtin: 1, required: 'yes', manifest: {} },
    { id: 'a.two', name: '   ', version: null, enabled: 'true', error: null, git: 1, rev: null },
    { id: 'a.three', name: 3, version: '2', enabled: true, error: 'broken', git: true, rev: 'r' }
]));
ok(normalized.ok, 'normalization list parses');
eq(normalized.rows.length, 3, 'truthy non-true flags do not filter rows');
eq(normalized.rows[0].name, 'a.one', 'empty name falls back to id');
eq(normalized.rows[0].version, '', 'non-string version falls back to empty');
eq(normalized.rows[0].enabled, false, 'non-true enabled is false');
eq(normalized.rows[0].error, '', 'non-string error falls back to empty');
eq(normalized.rows[0].git, false, 'non-true git is false');
eq(normalized.rows[0].rev, '', 'non-string rev falls back to empty');
ok(!('builtin' in normalized.rows[0]) && !('required' in normalized.rows[0]) && !('manifest' in normalized.rows[0]),
    'builtin/required/manifest are not copied');
eq(normalized.rows[1].name, '   ', 'whitespace-only name is kept');
eq(normalized.rows[2].name, 'a.three', 'non-string name falls back to id');
eq(normalized.rows[2].error, 'broken', 'string error is preserved');

const sourceRows = [
    { id: 'a.one', name: 'One', enabled: true, git: true, error: '', version: '1', rev: 'r' },
    { id: 'a.two', name: 'Two' }
];
const before = JSON.stringify(sourceRows);
parseList(JSON.stringify(sourceRows));
eq(JSON.stringify(sourceRows), before, 'parseList does not mutate its input');
eq(parseList(JSON.stringify(sourceRows)), parseList(JSON.stringify(sourceRows)), 'repeated parseList calls are deterministic');

// --- purity --------------------------------------------------------------
for (const name of ['process', 'require', 'module', 'Qt', 'Quickshell', 'XMLHttpRequest']) {
    ok(typeof sandbox[name] === 'undefined', 'module did not introduce global ' + name);
}
ok(typeof sandbox.USER_ID === 'undefined'
    || Object.prototype.toString.call(sandbox.USER_ID) === '[object RegExp]',
    'USER_ID, if exported, is a RegExp');
eq(toolPath('/cfg', {}), toolPath('/cfg', {}), 'toolPath is deterministic');

// --- consumer wiring -----------------------------------------------------
// Source-level check confirming PluginManager.qml calls the helper exports and
// treats a malformed list as an error rather than an empty success. Missing
// manager is a skip, not a failure.
const path = require('path');
const managerFile = path.join(path.dirname(file), 'PluginManager.qml');
if (fs.existsSync(managerFile)) {
    const manager = fs.readFileSync(managerFile, 'utf8');
    for (const name of ['toolPath', 'listCommand', 'command', 'removeArgs', 'updateArgs', 'parseList']) {
        ok(manager.indexOf('PluginCli.' + name) >= 0, 'PluginManager still calls PluginCli.' + name);
    }
    ok(/if\s*\(\s*!\s*parsed\.ok\s*\)/.test(manager), 'PluginManager treats parsed.ok === false as an error');
    ok(!/execDetached|sh -c/.test(manager), 'PluginManager owns bounded processes instead of shelling out');
} else {
    console.log('plugin-cli-store: PluginManager.qml not found, consumer wiring skipped');
}

if (bad) {
    console.error('plugin-cli-store: ' + checks + ' checks, ' + bad + ' failed');
    process.exit(1);
}
console.log('plugin-cli-store: PASS ' + checks + ' checks');
