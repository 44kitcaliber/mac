#!/bin/sh
# Offscreen parity of the shell's liquidglass.frag with its committed golden.
# The matching compositor render tests live in hyprlerp:
#   tests/render/LiquidMaskSDF.cpp, tests/render/BlurDamage.cpp, hyprtester layer.cpp
set -eu

root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
lerp_dir=$root/../lerp
if [ -n "${LERP_DIR:-}" ] && [ ! -d "$LERP_DIR/plugins/builtin" ] && [ ! -f "$LERP_DIR/shell.qml" ]; then
    lerp_dir=$LERP_DIR
fi
dev=${LERP_DEV:-}
if [ -z "$dev" ] && command -v lerp-dev >/dev/null 2>&1; then
    dev=$(command -v lerp-dev)
fi
if [ -z "$dev" ] && [ -x "$root/build/tools/lerp-dev" ]; then
    dev="$root/build/tools/lerp-dev"
fi
if [ -z "$dev" ] && [ -x "$lerp_dir/build/tools/lerp-dev" ]; then
    dev="$lerp_dir/build/tools/lerp-dev"
fi
if [ -z "$dev" ] || [ ! -x "$dev" ]; then
    echo "SKIP: liquid-visual: lerp-dev not found (set LERP_DEV or LERP_DIR)"
    exit 0
fi

[ -f "$root/config/quickshell/Mac/liquidglass.frag" ] || { echo "liquid-visual: missing shader"; exit 1; }
[ -f "$root/tests/fixtures/liquid-backdrop.png" ] || { echo "liquid-visual: missing backdrop fixture"; exit 1; }

cd "$root"
if LERP_SHELL_DIR="$root" "$dev" ui-visual \
    --qml "$root/config/quickshell/Mac/tests/liquid-visual.qml" \
    --golden "$root/config/quickshell/Mac/tools/goldens/liquid-visual.png" \
    --shader "$root/config/quickshell/Mac/liquidglass.frag" \
    --backdrop "$root/tests/fixtures/liquid-backdrop.png" \
    --backend opengl \
    --check; then
    exit 0
fi

echo "liquid-visual: FAIL" >&2
exit 1
