#!/bin/sh
# Check removed duplicates, look.toml sync, and lock/surface isolation.
set -eu

ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)

fail=0
err() {
    echo "sync-check: FAIL: $1" >&2
    fail=1
}

# Removed duplicates stay gone.
for gone in \
    shell.toml \
    desktop/shell.toml \
    desktop/ui/Recording.js \
    desktop/ui/SettingsSig.js \
    desktop/ui/I18n.js \
    desktop/ui/lang/es.js \
    desktop/ui/lang/ru.js \
    desktop/components/ToneMap.js \
    desktop/assets/fonts/OpenRunde-Regular.otf \
    desktop/assets/fonts/OpenRunde-Semibold.otf \
    settings/assets/fonts/OpenRunde-Regular.otf \
    settings/assets/fonts/OpenRunde-Semibold.otf \
    settings/liquidglass.frag.qsb \
    settings/ui/Fonts.js \
    settings/ui/I18n.js \
    settings/ui/lang/es.js \
    settings/ui/lang/ru.js \
    lock/I18n.js \
    lock/Glass.qml \
    lock/ContourGlow.qml \
    lock/MorphText.qml \
    lock/Glyph.qml \
    lock/_sdf.glsl \
    lock/contourglow.frag \
    lock/contourglow.frag.qsb \
    lock/glasstext.frag \
    lock/glasstext.frag.qsb \
    lock/liquidglass.frag \
    lock/liquidglass.frag.qsb \
    lock/fonts \
    greeter/I18n.js \
    greeter/Glass.qml \
    greeter/ContourGlow.qml \
    greeter/MorphText.qml \
    greeter/Glyph.qml \
    greeter/_sdf.glsl \
    greeter/contourglow.frag \
    greeter/contourglow.frag.qsb \
    greeter/glasstext.frag \
    greeter/glasstext.frag.qsb \
    greeter/liquidglass.frag \
    greeter/liquidglass.frag.qsb \
    greeter/fonts; do
    if [ -e "$ROOT/$gone" ]; then
        err "removed duplicate reappeared: $gone"
    fi
done

# look.toml stays synced into desktop/ and parses cleanly.
if [ ! -f "$ROOT/look.toml" ]; then
    err "missing root look.toml"
elif [ ! -f "$ROOT/desktop/look.toml" ]; then
    err "missing desktop/look.toml"
elif ! cmp -s "$ROOT/look.toml" "$ROOT/desktop/look.toml"; then
    err "drift detected between look.toml and desktop/look.toml"
elif command -v python3 >/dev/null 2>&1; then
    python3 - "$ROOT/look.toml" <<'PY' || err "look.toml failed validation"
import sys, tomllib
with open(sys.argv[1], "rb") as fh:
    doc = tomllib.load(fh)
assert doc["look"]["id"] == "mac", "look.id must be mac"
assert doc["look"]["name"], "look.name must be non-empty"
assert doc["look"]["version"], "look.version must be non-empty"
for k in ("desktop", "ui", "settings", "lock", "greeter", "surface", "compositor", "entry"):
    assert doc["paths"][k], f"paths.{k} missing"
assert isinstance(doc["settings"]["look_pages"], list) and len(doc["settings"]["look_pages"]) > 0
assert doc["contract"]["core_module"] == "Lerp.Core"
assert doc["contract"]["surface_module"] == "Look.Surface"
assert doc["contract"]["min_lerp_version"]
PY
fi

# lock/ stays self-contained, importing only Look.Surface.
LOCK_DIR="$ROOT/lock"
lock_offenders=$(grep -rnE '^[[:space:]]*\.?import[[:space:]]+(Lerp\.Core|Lerp\.Settings|Lerp\.SettingsBackend|Lerp\.System|Lerp\.Files|Lerp\.Plugins|LerpCore|UI|SettingsCore|LerpSystem|LerpMedia|LerpFiles|LerpPlugins|LerpSurface)\b|^[[:space:]]*\.?import[[:space:]]+["'\'']\.\./' "$LOCK_DIR" --include='*.qml' --include='*.js' || true)
if [ -n "$lock_offenders" ]; then
    err "lock/ imports outside itself/Look.Surface (violates lock isolation):\n$lock_offenders"
fi

# surface/ stays pure Qt UI with no desktop or runtime imports.
KIT_DIR="$ROOT/surface"
if [ ! -f "$KIT_DIR/qmldir" ]; then
    err "surface/qmldir missing"
fi
if [ ! -f "$KIT_DIR/SurfaceI18n.js" ]; then
    err "surface/SurfaceI18n.js missing"
fi
kit_offenders=$(grep -rnE '^[[:space:]]*\.?import[[:space:]]+(Lerp\.Core|Lerp\.Settings|Lerp\.SettingsBackend|Lerp\.System|Lerp\.Files|Lerp\.Plugins|LerpCore|UI|SettingsCore|LerpSystem|LerpMedia|LerpFiles|LerpPlugins|LerpSurface|Quickshell)\b|^[[:space:]]*\.?import[[:space:]]+["'\'']\.\./' "$KIT_DIR" --include='*.qml' --include='*.js' || true)
if [ -n "$kit_offenders" ]; then
    err "surface/ imports forbidden desktop or runtime modules:\n$kit_offenders"
fi
kit_leaks=$(grep -rnE 'Quickshell\.env\(["'\'']HOME["'\'']\)|/home/|systemctl|udisksctl|Greetd\.' "$KIT_DIR" --include='*.qml' --include='*.js' || true)
if [ -n "$kit_leaks" ]; then
    err "surface/ contains backend logic or HOME refs:\n$kit_leaks"
fi
for frag in "$KIT_DIR"/*.frag; do
    [ -f "$frag" ] || continue
    [ -s "$frag.qsb" ] || err "missing prebuilt shader: $frag.qsb"
done

[ "$fail" -eq 0 ] || exit 1
echo "sync-check: ok"
