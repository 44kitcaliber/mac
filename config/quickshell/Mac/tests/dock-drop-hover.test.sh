#!/bin/sh
# Offscreen: the Dock's Trash/folder drop-hover darkening (components/dock/DockDropHover.qml) enters and
# always clears on exit, drop, another Dock target, drag end and a lost exit; DockWindow wires its tiles
# through it instead of a per-tile latch.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
dock=$root/components/DockWindow.qml
fail=0
# Wiring: one Dock-wide owner, tiles lit only through it and Qt's containsDrag.
grep -q 'DockDropHover { id: dropHover }' "$dock" || { echo "dock-drop-hover: DockWindow lacks the DockDropHover owner" >&2; fail=1; }
grep -q 'pressed: ma.pressed || cellDrop.lit' "$dock" || { echo "dock-drop-hover: tile darkening is not driven by cellDrop.lit" >&2; fail=1; }
grep -q 'dropHover.isLit(cell.key, containsDrag)' "$dock" || { echo "dock-drop-hover: cellDrop.lit ignores containsDrag" >&2; fail=1; }
if grep -Eq 'property bool hot\b|hot = ' "$dock"; then echo "dock-drop-hover: per-tile hot latch is back" >&2; fail=1; fi
for k in 'onExited: { dropHover.left(cell.key)' 'dropHover.left(cell.key);' 'onTriggered: { dropHover.clear();'; do
    grep -qF "$k" "$dock" || { echo "dock-drop-hover: DockWindow misses reset: $k" >&2; fail=1; }
done
[ "$fail" -eq 0 ] || { echo "dock-drop-hover: FAILED" >&2; exit 1; }

tmp=$(mktemp -d "${TMPDIR:-/tmp}/lerp-dock-drop-hover.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM
cp "$root/components/dock/DockDropHover.qml" "$root/tests/dock-drop-hover-smoke.qml" "$tmp/"
qml=""
for c in qml6 /usr/lib/qt6/bin/qml6 qml /usr/lib/qt6/bin/qml; do
    if command -v "$c" >/dev/null 2>&1; then qml=$c; break; fi
done
[ -n "$qml" ] || { echo "dock-drop-hover: no Qt Quick runtime (skipped)"; exit 0; }
log="$tmp/log"
if QT_ASSUME_STDERR_HAS_CONSOLE=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
     timeout 30 "$qml" "$tmp/dock-drop-hover-smoke.qml" >"$log" 2>&1 \
   && grep -q 'dock-drop-hover: .* checks passed' "$log" \
   && ! grep -Eq 'TypeError|ReferenceError|is not defined|is not a function|Cannot read property|FAIL' "$log"; then
    sed -n 's/^qml: \(dock-drop-hover:.*\)/  \1/p' "$log"
    echo "dock-drop-hover: ok"
else
    cat "$log"
    echo "dock-drop-hover: FAILED" >&2
    exit 1
fi
