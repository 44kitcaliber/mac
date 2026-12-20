// Dock style sources (core lib/DockStyle.js): Lerp sets no overrides, presets mix per category.
const fs = require('fs'), vm = require('vm');
const { resolveAsset } = require('./_siblings');
const code = fs.readFileSync(resolveAsset('lib/DockStyle.js'), 'utf8').replace('.pragma library', '');
const S = {};
vm.createContext(S);
vm.runInContext(code, S);

let bad = 0;
const eq = (actual, expected, msg) => {
  const a = JSON.stringify(actual), e = JSON.stringify(expected);
  if (a !== e) { console.error('dock-style: ' + msg + '\n  expected ' + e + '\n  got      ' + a); bad++; }
};

const env = { dark: true, frost: false, h: 62, tintK: 0.5, iconStyle: 'default', userTintColor: '' };

// Unset or unknown sources fall back to Lerp, which must leave the compositor's global glass alone.
eq(S.sourceOf({}, 'shader'), 'lerp', 'unset source is lerp');
eq(S.sourceOf({ styleTint: 'bogus' }, 'tint'), 'lerp', 'unknown source is lerp');
eq(S.overall({}), 'lerp', 'all-lerp overall');
eq(S.overall({ styleShader: 'wacos', styleTint: 'tahoe' }), 'mixed', 'differing categories read as mixed');
eq(S.shader('lerp', env), { blur: -1, thickness: -1, bezel: -1, dispersion: -1, profile: 'inherit' }, 'lerp lens inherits');
eq(S.tint('lerp', env), { tint: -1, tintColor: '', saturation: -1, veil: 0, grain: -1 }, 'lerp tint inherits');
eq(S.rim('lerp', env), { rim: -1, outline: 0, highlight: 0, menuBorder: true }, 'lerp rim keeps the menu border');
eq(S.pads('lerp', 64), { h: 10, top: 8, bottom: 9 }, 'lerp padding is fixed');
eq(S.presetSizes('lerp'), { iconSize: 52, spacing: 6, margin: 6, cornerRadius: 18 }, 'lerp sizes are the pre-WacOS defaults');

// WacOS lens: blur 6, pull 0.8 x H (60 cap), band 0.25 x H (20 cap), dispersion 0.10, squircle.
eq(S.shader('wacos', env), { blur: 6, thickness: 0.8 * 62, bezel: 15.5, dispersion: 0.1, profile: 'squircle' }, 'wacos lens');
eq(S.shader('wacos', { h: 100 }).thickness, 60, 'wacos pull caps at 60');
eq(S.shader('tahoe', { h: 84 }), { blur: 6, thickness: 60, bezel: 20, dispersion: 0, profile: 'squircle' }, 'tahoe lens at the measured 84 pt Dock');
eq(S.tint('tahoe', env).tint, -1, 'tahoe tint follows the glass Tint');
eq(S.tint('wacos', env).tintColor, '#47474a', 'wacos dark grey');
eq(S.tint('wacos', { ...env, userTintColor: '#112233' }).tintColor, '#112233', 'a custom glass tint colour wins');
eq(S.pads('tahoe', 64), { h: 10, top: 10, bottom: 10 }, 'tahoe padding at 64 pt');

// Picking a geometry source writes its sizes; picking Custom prefills from the previous source.
eq(S.pickPatch('geometry', 'tahoe', 'lerp', env, {}), { styleGeometry: 'tahoe', iconSize: 64, spacing: 4, margin: 5, cornerRadius: 28 }, 'tahoe geometry patch');
const pre = S.pickPatch('shader', 'custom', 'wacos', env, {});
eq([pre.styleShader, pre.customBlur, pre.customDispersion, pre.customProfile], ['custom', 6, 0.1, 'squircle'], 'custom lens prefilled from wacos');
const fromLerp = S.pickPatch('shader', 'custom', 'lerp', { ...env, lerp: { blur: 4, thickness: 12, bezel: 9, dispersion: 0.03 } }, {});
eq([fromLerp.customBlur, fromLerp.customThickness, fromLerp.customBezel, fromLerp.customProfile], [4, 12, 9, 'convex'], 'custom lens prefilled from the lerp estimates');
eq(S.pickPatch('tint', 'custom', 'custom', env, {}), { styleTint: 'custom' }, 're-picking custom keeps the custom values');
const all = S.presetPatch('wacos', env, {});
eq([all.styleShader, all.styleTint, all.styleRim, all.styleGeometry, all.iconSize], ['wacos', 'wacos', 'wacos', 'wacos', 48], 'top-level preset sets every category');

if (bad) process.exit(1);
console.log('dock-style: ok');
