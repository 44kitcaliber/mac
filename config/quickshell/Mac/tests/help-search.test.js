// Help-menu search (components/HelpSearch.js): tree search, style sources and pointer motion.
const H = require('../components/HelpSearch.js');
let bad = 0;
const eq = (actual, expected, msg) => {
  const a = JSON.stringify(actual), e = JSON.stringify(expected);
  if (a !== e) { console.error('help-search: ' + msg + '\n  expected ' + e + '\n  got      ' + a); bad++; }
};
const near = (a, b, msg) => { if (Math.abs(a - b) > 1e-6) { console.error('help-search: ' + msg + ': ' + a + ' != ' + b); bad++; } };

const it = (label, extra) => Object.assign({ label, visible: true, separator: false, enabled: true, hasChildren: false, children: [] }, extra || {});
const sub = (label, children, extra) => it(label, Object.assign({ hasChildren: true, children }, extra || {}));
// The Tahoe probe app's menus (VMs/re-bench/helpprobe.swift).
const deepest = it('Zebra Deepest Quokka');
const roots = [
  sub('Zebra', [
    it('Zebra Alpha'),
    it('Zebra Bravo'),
    sub('Zebra Nest', [it('Zebra Deep One'), sub('Zebra Deep Two', [deepest, it('Zebra Deepest Wombat')])]),
    it('', { separator: true }),
    it('Quokka Export…', { enabled: false })
  ]),
  sub('Quokka', [it('Quokka Rename'), it('Quokka Duplicate'), sub('Quokka Arrange', [it('Quokka Left'), it('Quokka Right'), it('Quokka Centre')])]),
  sub('Help', [it('HelpProbe Help'), it('Quokka Release Notes')])
];

// Sources: default and unknown values are Lerp (no search field); the preset sets both categories.
eq(H.sourceOf({}, 'search'), 'lerp', 'unset search source');
eq(H.sourceOf({ helpPointerStyle: 'bogus' }, 'pointer'), 'lerp', 'unknown pointer source');
eq(H.overall({ helpSearchStyle: 'tahoe' }), 'mixed', 'mixed sources');
eq(H.overall(H.presetPatch('tahoe')), 'tahoe', 'tahoe preset');
eq(H.presetPatch('lerp'), { helpSearchStyle: 'lerp', helpPointerStyle: 'lerp', helpBackingStyle: 'lerp' }, 'lerp preset patch');
eq(H.overall({ helpSearchStyle: 'tahoe', helpPointerStyle: 'tahoe' }), 'mixed', 'dim backing still Lerp is mixed');
eq(H.sourceOf(H.presetPatch('tahoe'), 'backing'), 'tahoe', 'tahoe preset turns the dim backing off');

eq(['Help', 'HELP', 'Hilfe', '帮助', 'Aide'].map(H.isHelpTitle), [true, true, true, true, true], 'help titles');
eq(H.isHelpTitle('Helper'), false, 'not a help title');

const titles = q => H.search(roots, q).map(r => r.title);
// Tahoe titles a nested result "Parent > Item"; top-level menu items show just the item.
eq(titles('deepest quokka'), ['Zebra Deep Two > Zebra Deepest Quokka'], 'nested result title');
eq(H.search(roots, 'deepest quokka')[0].path.map(x => x.label), ['Zebra', 'Zebra Nest', 'Zebra Deep Two', 'Zebra Deepest Quokka'], 'path from the top-level menu');
eq(H.search(roots, 'deepest quokka')[0].item === deepest, true, 'result carries the live item');
// The Help menu's own items are not searched; disabled items are listed but marked.
eq(titles('release'), [], 'help menu items are excluded');
const exp = H.search(roots, 'export');
eq([exp.length, exp[0].title, exp[0].enabled], [1, 'Quokka Export…', false], 'disabled items are listed');
// Leaf-start matches rank before path-only matches; submenu titles themselves are not results.
eq(titles('quokka').slice(0, 3), ['Quokka Export…', 'Quokka Rename', 'Quokka Duplicate'], 'leaf matches first, tree order');
eq(titles('arrange'), ['Quokka Arrange > Quokka Left', 'Quokka Arrange > Quokka Right', 'Quokka Arrange > Quokka Centre'], 'path matches list the submenu items');
eq(titles('  '), [], 'blank query');
eq(H.search(roots, 'a', { limit: 2 }).length, 2, 'limit');
eq(H.unloaded([sub('File', [sub('Recent', [])])]).map(x => x.label), ['Recent'], 'lazy submenus are found');

// Pointer: right of the item (x = maxX - 12, y = midY - 28) unless that runs off screen.
eq(H.pointerPlacement(100, 276, 200, 1920), { right: true, x: 264, y: 172 }, 'pointer to the right');
eq(H.pointerPlacement(1700, 1900, 200, 1920), { right: false, x: 1596, y: 172 }, 'pointer flips left');
// With the Help menu's rect to avoid, the pointer takes the free side when the right one is covered.
const help = { x: 300, y: 30, w: 360, h: 300 };
eq(H.pointerPlacement(200, 290, 100, 1920, help).right, false, 'pointer avoids the Help menu');
eq(H.pointerPlacement(700, 900, 100, 1920, help).right, true, 'pointer stays right when clear');
// Opened menus sit behind Help: the first candidate whose marked row Help does not cover wins.
eq(H.placeMenu([445, 213, 300 - 232 - 4], 232, 84, 108, help, 1920), 64, 'cascade moves beside the Help menu');
eq(H.placeMenu([445, 213], 232, 400, 424, help, 1920), 445, 'row below the Help menu keeps the normal side');
eq(H.placeMenu([700], 232, 84, 108, help, 1920), 700, 'clear menus stay put');
eq(H.placeMenu([1800], 232, 84, 108, null, 1920), 1682, 'clamped to the screen like MenuPopoverBase');
// A cascade must not cover the menu it comes from: the left side over the parent loses to beside-Help.
const par = [{ x: 47, y: 30, w: 232, h: 90 }];
eq(H.placeMenu([282, 6, 47, 664], 232, 84, 108, help, 1920, par, 80, 160), 664, 'cascade skips its parent');
// ...but may overlap it by the usual 4 pt, and must also clear menus further up the path.
const chain = [{ x: 664, y: 80, w: 232, h: 60 }, { x: 47, y: 30, w: 232, h: 120 }];
eq(H.placeMenu([892, 436, 47, 664], 232, 104, 128, help, 1920, chain, 100, 150), 892, 'deeper cascade continues right');
eq(H.placeMenu([400, 350], 232, 84, 108, { x: 0, y: 0, w: 1920, h: 1080 }, 1920), 400, 'unavoidable: first candidate');
// Pop: 1 -> 1.1 at 0.1 s -> 1 at 0.2 s.
near(H.popScale(0), 1, 'pop start'); near(H.popScale(0.1), 1.1, 'pop peak'); near(H.popScale(0.2), 1, 'pop end');
// Bob: still until 0.2 + 1/6 s, then a 2 pt circle every 1/0.6 s, in 15 fps steps.
const rest = H.pointerOffset(0.3, true);
eq([rest.x, rest.y, rest.scale], [8, 12, 1], 'rests centred between pop and bob');
const t0 = 0.2 + 1 / 6;
const a = H.pointerOffset(t0, true);
near(a.x, 8, 'bob starts at rest x'); near(a.y, 12, 'bob starts at rest y');
// 6 frames in (0.4 s): phase 0.24 turns; the right-hand pointer heads up and away from the item.
const q = H.pointerOffset(t0 + 0.4 + 1e-9, true), ph = 2 * Math.PI * (0.6 * 0.4 - 0.25);
near(q.x, 10 + 2 * Math.sin(ph), 'bob x at 0.4 s'); near(q.y, 12 - 2 * Math.cos(ph), 'bob y at 0.4 s');
const full = H.pointerOffset(t0 + 1 / 0.6 + 0.001, true);
near(Math.hypot(full.x - 8, full.y - 12) < 0.9 ? 0 : 1, 0, 'one turn returns near the start');
eq(H.pointerOffset(t0 + 0.07, true).x === H.pointerOffset(t0 + 0.1, true).x, true, '15 fps steps');

if (bad) process.exit(1);
console.log('help-search: ok');
