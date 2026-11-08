// Shape math must produce finite, valid paths (run: node tests/glassshape.test.js)
const assert = require('node:assert/strict');
const fs = require('fs'), vm = require('vm'), path = require('path');
const code = fs.readFileSync(path.join(__dirname, '..', 'GlassShape.js'), 'utf8').replace('.pragma library', '');
const sandbox = { Math, console }; vm.createContext(sandbox); vm.runInContext(code, sandbox);

const svgTail = sandbox.svg(0, 0, 220, 64, 18, 110, 34, 10, 6);
const svgFlat = sandbox.svg(0, 0, 220, 64, 18, 110, 0, 0, 0);
assert.match(svgFlat, /^[MLCZ0-9. ]+$/, 'flat outline has only commands and finite coordinates');
assert.match(svgTail, /^[MLQCZ0-9. ]+$/, 'tailed outline has only commands and finite coordinates');
assert.equal(svgFlat.replace(/[^A-Z]/g, ''), 'MLCLCLCLCZ', 'flat outline closes a rounded rectangle');
assert.equal(svgTail.replace(/[^A-Z]/g, ''), 'MLCLCLQLQLQLCLCZ', 'tailed outline adds the tip and fillets');
const tip = svgTail.match(/Q110\.00 ([0-9.]+) ([0-9.]+) ([0-9.]+)/);
assert.ok(tip, 'a quadratic control point centers the tip at the requested x');
const controlY = Number(tip[1]);
const endY = Number(tip[3]);
assert.ok(Math.abs((controlY + endY) / 2 - 74) < 0.01, 'the rounded tip extends 10 pixels below the body');

// A narrow body narrows the tail so its base stays on the straight part of the
// lower edge; both clamped positions must stay inside the body.
const xCoords = a => {
  const out = [];
  for (const s of a) {
    if (s[0] === 'M' || s[0] === 'L') out.push(s[1]);
    else if (s[0] === 'C') out.push(s[1], s[3], s[5]);
    else if (s[0] === 'Q') out.push(s[1], s[3]);
  }
  return out;
};
for (const [w, tx] of [[220, -1000], [220, 1000], [60, -1000], [60, 1000]]) {
  const xs = xCoords(sandbox.cmds(0, 0, w, 64, 18, tx, 34, 10, 6));
  assert.ok(xs.every(v => v >= 0 && v <= w), `tail x stays inside a ${w} px body at tx=${tx}: ${xs}`);
}
const narrow = sandbox.cmds(0, 0, 60, 64, 18, 1000, 34, 10, 6);
const corner = 18 * 1.12;
assert.ok(narrow[10][3] >= corner && narrow[5][1] <= 60 - corner,
  'a narrow tail base stays on the straight lower edge');
assert.equal(sandbox.cmds(0, 0, 21, 64, 18, 1000, 34, 10, 6).filter(s => s[0] === 'Q').length, 0,
  'a body with no straight lower edge omits the tail instead of escaping the outline');
console.log('glassshape: ok');
