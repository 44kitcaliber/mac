// ui/ is the UI QML module. It is installed or symlinked as a module outside
// this tree (for example ~/.local/share/lerp/qml/UI), so a relative
// import that climbs out of ui/ (such as `import "../services"`) cannot resolve
// there and breaks the whole shell at load time. ui/ must remain inert.
const fs = require('fs');
const path = require('path');
const assert = require('assert');
const { fileURLToPath } = require('node:url');
const root = path.join(__dirname, '..');
const uiDir = path.join(root, 'ui');

const walk = dir => fs.readdirSync(dir, { withFileTypes: true }).flatMap(e => {
  const full = path.join(dir, e.name);
  if (e.isDirectory()) return walk(full);
  return /\.(qml|js)$/.test(e.name) ? [full] : [];
});

const quotedImport = /^\s*\.?import\s+["']([^"']+)["']/;
function escapes(line, file) {
  const imported = quotedImport.exec(line);
  if (!imported) return false;
  const specifier = imported[1];
  let target;
  try {
    if (specifier.startsWith('file:')) {
      target = fileURLToPath(specifier);
    } else {
      if (/^[a-z][a-z0-9+.-]*:/i.test(specifier)) return true;
      target = path.resolve(path.dirname(file), decodeURIComponent(specifier));
    }
  } catch {
    return true;
  }
  const relative = path.relative(uiDir, target);
  return relative === '..' || relative.startsWith('..' + path.sep);
}
const offenders = [];
for (const file of walk(uiDir)) {
  fs.readFileSync(file, 'utf8').split('\n').forEach((line, i) => {
    if (escapes(line, file)) offenders.push(path.relative(root, file) + ':' + (i + 1) + ': ' + line.trim());
  });
}
assert.deepStrictEqual(offenders, [], 'ui/ must not import outside itself:\n' + offenders.join('\n'));

// The rule must be able to fire: a known-bad line matches the pattern.
const example = path.join(uiDir, 'Example.qml');
assert(escapes('import "../services"', example));
assert(escapes('.import "../services/helper.js" as Helper', example));
assert(escapes('import "nested/../../services"', example));
assert(escapes('import "%2e%2e/services"', example));
assert(escapes('import "file:///outside/UI"', example));
assert(!escapes('import UI', example));
assert(!escapes('import "../Fonts.js" as Fonts', path.join(uiDir, 'nested/Example.qml')));
