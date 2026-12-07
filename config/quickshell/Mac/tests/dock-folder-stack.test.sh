#!/bin/sh
# Offscreen: the Dock folder stack opens as a Fan or a Grid (Automatic, chosen, side Dock), reopens
# after it closed (also mid-close), and its anchor follows the tile's geometry. Stub UI/LerpCore/
# LerpFiles modules and stub DockContextMenu/DockStackCartouche; no compositor.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lerp-dock-folder-stack.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM
cp -R "$root/tests/qml-stubs-dock-folder-stack/." "$tmp/"
cp "$root/components/DockFolderStack.qml" "$root/components/DockStackFan.js" "$root/tests/dock-folder-stack-smoke.qml" "$tmp/"
qml=""
for c in qml6 /usr/lib/qt6/bin/qml6 qml /usr/lib/qt6/bin/qml; do
    if command -v "$c" >/dev/null 2>&1; then qml=$c; break; fi
done
[ -n "$qml" ] || { echo "dock-folder-stack: no Qt Quick runtime (skipped)"; exit 0; }
log="$tmp/log"
if QT_ASSUME_STDERR_HAS_CONSOLE=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
     timeout 30 "$qml" -I "$tmp" "$tmp/dock-folder-stack-smoke.qml" >"$log" 2>&1 \
   && grep -q 'dock-folder-stack: done' "$log" \
   && ! grep -Eq 'TypeError|ReferenceError|is not defined|is not a function|Cannot read property|Binding loop|Unable to assign|is not a type|is not installed|FAIL' "$log"; then
    echo "dock-folder-stack: ok"
else
    cat "$log"
    echo "dock-folder-stack: FAILED" >&2
    exit 1
fi
