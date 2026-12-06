#!/bin/sh
# Offscreen: Dock style settings (style*/custom* on the Dock root) reach DockGlassChrome's
# BackdropShape properties, which the real LerpSystem.BackdropShape sends as set_material/set_lens.
# Stub UI/LerpCore/LerpSystem modules (LerpCore carries the real DockStyle.js); no compositor.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
repo_root=$(CDPATH='' cd -- "$root/../../.." && pwd)
core_dir=${LERP_CORE_DIR:-$repo_root/../core}
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lerp-dock-glass-chrome.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM
cp -R "$root/tests/qml-stubs-dock-glass-chrome/." "$tmp/"
cp "$core_dir/qml/LerpCore/lib/DockStyle.js" "$tmp/LerpCore/"
cp "$root/components/dock/DockGlassChrome.qml" "$tmp/"
cp "$root/tests/dock-glass-chrome-smoke.qml" "$tmp/"
qml=""
for c in qml6 /usr/lib/qt6/bin/qml6 qml /usr/lib/qt6/bin/qml; do
    if command -v "$c" >/dev/null 2>&1; then qml=$c; break; fi
done
[ -n "$qml" ] || { echo "dock-glass-chrome: no Qt Quick runtime (skipped)"; exit 0; }
log="$tmp/log"
if QT_ASSUME_STDERR_HAS_CONSOLE=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
     timeout 30 "$qml" -I "$tmp" "$tmp/dock-glass-chrome-smoke.qml" >"$log" 2>&1 \
   && ! grep -Eq 'TypeError|ReferenceError|is not defined|is not a function|Cannot read property|FAIL' "$log"; then
    sed -n 's/^qml: \(dock-glass-chrome:.*\)/  \1/p' "$log"
    echo "dock-glass-chrome: ok"
else
    cat "$log"
    echo "dock-glass-chrome: FAILED" >&2
    exit 1
fi
