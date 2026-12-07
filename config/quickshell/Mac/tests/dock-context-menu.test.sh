#!/bin/sh
# Offscreen: DockContextMenu cascades (Options > Sort by, List view folder submenus filled later,
# left flip at the screen edge). Stub DockGlassPanel/UI/LerpCore; no compositor.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lerp-dock-context-menu.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM
cp -R "$root/tests/qml-stubs-dock-context-menu/." "$tmp/"
mkdir -p "$tmp/Mac/components/dock"
cp "$root/components/dock/DockContextMenu.qml" "$tmp/Mac/components/dock/"
cp "$root/tests/dock-context-menu-smoke.qml" "$tmp/Mac/components/"
qml=""
for c in qml6 /usr/lib/qt6/bin/qml6 qml /usr/lib/qt6/bin/qml; do
    if command -v "$c" >/dev/null 2>&1; then qml=$c; break; fi
done
[ -n "$qml" ] || { echo "dock-context-menu: no Qt Quick runtime (skipped)"; exit 0; }
log="$tmp/log"
if QT_ASSUME_STDERR_HAS_CONSOLE=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
     timeout 30 "$qml" -I "$tmp" "$tmp/Mac/components/dock-context-menu-smoke.qml" >"$log" 2>&1 \
   && grep -q 'dock-context-menu: done' "$log" \
   && ! grep -Eq 'TypeError|ReferenceError|is not defined|is not a function|Cannot read property|Binding loop|Unable to assign|is not a type|is not installed|FAIL' "$log"; then
    echo "dock-context-menu: ok"
else
    cat "$log"
    echo "dock-context-menu: FAILED" >&2
    exit 1
fi
