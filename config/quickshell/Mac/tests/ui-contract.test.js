'use strict';

// Mechanically validates ui/ui-contract.json against ui/qmldir and the UI
// component sources, walking local base types when a semantic primitive wraps
// a shell-specific base control (e.g., Toggle -> GlassSwitch).
const fs = require('fs');
const path = require('path');

const uiDir = path.join(__dirname, '..', 'ui');
const contractPath = path.join(uiDir, 'ui-contract.json');
const qmldirPath = path.join(uiDir, 'qmldir');

let bad = 0;
function fail(msg) {
  console.error('ui-contract: ' + msg);
  bad++;
}

function stripComments(src) {
  return src.replace(/\/\*[\s\S]*?\*\//g, '').replace(/\/\/[^\n]*/g, '');
}

// Parse top-level root type, root-level properties, and root-level signals.
function parseQmlRoot(filePath) {
  const src = stripComments(fs.readFileSync(filePath, 'utf8'));
  const lines = src.split('\n');
  let rootType = null;
  let inRoot = false;
  let depth = 0;
  const props = new Set();
  const signals = new Set();

  for (const rawLine of lines) {
    const line = rawLine.trim();
    if (!inRoot) {
      if (!line || line.startsWith('pragma ') || line.startsWith('import ')) continue;
      const m = /^([A-Za-z_][\w.]*)\s*\{/.exec(line);
      if (m) {
        rootType = m[1];
        inRoot = true;
        depth = 0;
        for (const ch of rawLine) {
          if (ch === '{') depth++;
          else if (ch === '}') depth--;
        }
      }
      continue;
    }

    if (depth === 1) {
      const propMatch = /^(?:(?:default|readonly|required)\s+)*property\s+(?:alias|list<[^>]+>|[A-Za-z_][\w.]*)\s+([A-Za-z_]\w*)\b/.exec(line);
      if (propMatch) props.add(propMatch[1]);
      const sigMatch = /^signal\s+([A-Za-z_]\w*)\b/.exec(line);
      if (sigMatch) signals.add(sigMatch[1]);
    }

    for (const ch of rawLine) {
      if (ch === '{') depth++;
      else if (ch === '}') depth--;
    }
    if (depth <= 0) break;
  }

  return { rootType, props, signals };
}

// Standard Qt built-in members inherited when a primitive extends a Qt base type directly.
const QT_BASE_MEMBERS = {
  Text: { props: ['text'], signals: [] },
  'QQC.ComboBox': { props: ['currentIndex', 'model'], signals: ['activated'] },
  'QQC.Popup': { props: ['opened'], signals: ['opened', 'closed'] },
};

// Parse ui/qmldir.
const qmldir = new Map();
for (const raw of fs.readFileSync(qmldirPath, 'utf8').split('\n')) {
  const line = raw.trim();
  if (!line || line.startsWith('module ') || line.startsWith('#')) continue;
  const m = /^(singleton\s+)?([A-Za-z_][\w.]*)\s+(\d+\.\d+)\s+(\S+)$/.exec(line);
  if (!m) {
    fail('unparseable qmldir line: ' + line);
    continue;
  }
  qmldir.set(m[2], { singleton: Boolean(m[1]), version: m[3], file: m[4] });
}

// Load and validate ui-contract.json.
let contract;
try {
  contract = JSON.parse(fs.readFileSync(contractPath, 'utf8'));
} catch (err) {
  console.error('ui-contract: invalid JSON in ui/ui-contract.json: ' + err.message);
  process.exit(1);
}

if (contract.contractVersion !== 1) fail('contractVersion must be 1');
if (typeof contract.description !== 'string' || contract.description.trim() === '')
  fail('description must be a non-empty string');
if (!contract.primitives || typeof contract.primitives !== 'object' || Array.isArray(contract.primitives))
  fail('primitives must be an object');
if (!Array.isArray(contract.shellSpecific))
  fail('shellSpecific must be an array');

const primitiveNames = contract.primitives && typeof contract.primitives === 'object'
  ? Object.keys(contract.primitives)
  : [];
const shellSpecificSet = new Set();

if (Array.isArray(contract.shellSpecific)) {
  for (const name of contract.shellSpecific) {
    if (typeof name !== 'string' || name === '') {
      fail('shellSpecific contains a non-string or empty entry');
      continue;
    }
    if (shellSpecificSet.has(name)) fail('duplicate shellSpecific entry: ' + name);
    shellSpecificSet.add(name);
    if (!qmldir.has(name)) fail('shellSpecific entry is not registered in ui/qmldir: ' + name);
  }
}

// Resolve all properties/signals of a component including its local UI base chain.
const parsedCache = new Map();
function collectMembers(typeName, seen = new Set()) {
  const result = { props: new Set(), signals: new Set() };
  if (seen.has(typeName)) return result;
  seen.add(typeName);

  const entry = qmldir.get(typeName);
  if (!entry) return result;
  const fullPath = path.join(uiDir, entry.file);
  if (!fs.existsSync(fullPath)) return result;

  if (!parsedCache.has(fullPath)) parsedCache.set(fullPath, parseQmlRoot(fullPath));
  const parsed = parsedCache.get(fullPath);
  for (const p of parsed.props) result.props.add(p);
  for (const s of parsed.signals) result.signals.add(s);

  if (parsed.rootType) {
    if (qmldir.has(parsed.rootType)) {
      const parent = collectMembers(parsed.rootType, seen);
      for (const p of parent.props) result.props.add(p);
      for (const s of parent.signals) result.signals.add(s);
    } else if (QT_BASE_MEMBERS[parsed.rootType]) {
      for (const p of QT_BASE_MEMBERS[parsed.rootType].props) result.props.add(p);
      for (const s of QT_BASE_MEMBERS[parsed.rootType].signals) result.signals.add(s);
    }
  }
  return result;
}

const primitiveSet = new Set(primitiveNames);
for (const name of primitiveNames) {
  if (shellSpecificSet.has(name)) fail(name + ' appears in both primitives and shellSpecific');

  const spec = contract.primitives[name];
  if (!spec || typeof spec !== 'object' || Array.isArray(spec)) {
    fail(name + ' contract entry must be an object');
    continue;
  }

  const reg = qmldir.get(name);
  if (!reg) {
    fail('primitive ' + name + ' is not registered in ui/qmldir');
    continue;
  }
  if (spec.file !== reg.file)
    fail('primitive ' + name + ' file mismatch: contract has ' + spec.file + ', qmldir has ' + reg.file);
  if (spec.singleton === true && !reg.singleton)
    fail('primitive ' + name + ' is declared singleton in contract but not in ui/qmldir');

  const fullPath = path.join(uiDir, spec.file);
  if (!fs.existsSync(fullPath)) {
    fail('primitive ' + name + ' file is missing: ' + spec.file);
    continue;
  }

  if (!Array.isArray(spec.requiredProperties)) {
    fail('primitive ' + name + ' requiredProperties must be an array');
    continue;
  }
  if (!Array.isArray(spec.requiredSignals)) {
    fail('primitive ' + name + ' requiredSignals must be an array');
    continue;
  }

  const members = collectMembers(name);
  for (const prop of spec.requiredProperties) {
    if (!members.props.has(prop))
      fail('primitive ' + name + ' (' + spec.file + ') is missing required property: ' + prop);
  }
  for (const sig of spec.requiredSignals) {
    if (!members.signals.has(sig))
      fail('primitive ' + name + ' (' + spec.file + ') is missing required signal: ' + sig);
  }
}

// Every qmldir export must be classified in either primitives or shellSpecific.
for (const name of qmldir.keys()) {
  if (!primitiveSet.has(name) && !shellSpecificSet.has(name))
    fail('ui/qmldir export is missing from ui-contract.json (neither primitives nor shellSpecific): ' + name);
}

if (bad) process.exit(1);
console.log('ui-contract: ok (' + primitiveNames.length + ' primitives, ' + shellSpecificSet.size + ' shell-specific)');
