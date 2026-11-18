#!/bin/sh
# Verify zero unintended drift across shared JS/i18n files, shell.toml sync,
# and LerpLock process isolation (Invariant #1).
set -eu

ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)

fail=0
err() {
    echo "sync-check: FAIL: $1" >&2
    fail=1
}

# 1. Removed exact duplicates must stay gone.
for gone in \
    config/quickshell/Mac/ui/Recording.js \
    config/quickshell/Mac/ui/SettingsSig.js \
    config/quickshell/Mac/ui/I18n.js \
    config/quickshell/Mac/ui/lang/es.js \
    config/quickshell/Mac/ui/lang/ru.js \
    config/quickshell/Mac/components/ToneMap.js \
    config/quickshell/LerpSettings/ui/Fonts.js \
    config/quickshell/LerpSettings/ui/I18n.js \
    config/quickshell/LerpSettings/ui/lang/es.js \
    config/quickshell/LerpSettings/ui/lang/ru.js; do
    if [ -e "$ROOT/$gone" ]; then
        err "removed duplicate reappeared: $gone"
    fi
done

# 2. shell.toml contract exists, stays synced into Mac, and parses cleanly.
if [ ! -f "$ROOT/shell.toml" ]; then
    err "missing root shell.toml"
elif [ ! -f "$ROOT/config/quickshell/Mac/shell.toml" ]; then
    err "missing config/quickshell/Mac/shell.toml"
elif ! cmp -s "$ROOT/shell.toml" "$ROOT/config/quickshell/Mac/shell.toml"; then
    err "drift detected between shell.toml and config/quickshell/Mac/shell.toml"
elif command -v python3 >/dev/null 2>&1; then
    python3 - "$ROOT/shell.toml" <<'PY' || err "shell.toml failed validation"
import sys, tomllib
with open(sys.argv[1], "rb") as fh:
    doc = tomllib.load(fh)
assert doc["shell"]["id"] == "mac", "shell.id must be mac"
assert doc["shell"]["name"], "shell.name must be non-empty"
assert doc["shell"]["version"], "shell.version must be non-empty"
for k in ("quickshell", "ui", "lock", "settings", "entry"):
    assert doc["paths"][k], f"paths.{k} missing"
assert isinstance(doc["settings"]["shell_pages"], list) and len(doc["settings"]["shell_pages"]) > 0
assert doc["contract"]["core_module"] == "LerpCore"
assert doc["contract"]["min_core_version"]
PY
fi

# 3. LerpLock stays self-contained/isolated (Invariant #1).
LOCK_DIR="$ROOT/config/quickshell/LerpLock"
if [ ! -f "$LOCK_DIR/I18n.js" ]; then
    err "LerpLock/I18n.js missing (LerpLock must remain self-contained)"
fi
lock_offenders=$(grep -rnE '^[[:space:]]*\.?import[[:space:]]+(LerpCore|UI|SettingsCore|LerpSystem|LerpMedia|LerpFiles|LerpPlugins|LerpSurface)\b|^[[:space:]]*\.?import[[:space:]]+["'\'']\.\./' "$LOCK_DIR" --include='*.qml' --include='*.js' || true)
if [ -n "$lock_offenders" ]; then
    err "LerpLock imports outside itself (violates lock isolation):\n$lock_offenders"
fi

[ "$fail" -eq 0 ] || exit 1
echo "sync-check: ok"
