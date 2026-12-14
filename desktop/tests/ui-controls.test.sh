#!/bin/sh
# Offscreen regression instantiation of ui/ controls (a11y names, avatar fallback).
# Skips cleanly without a Qt6 qml runtime. Optional $1 = ui dir.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
ui=${1:-$root/ui}
qml=""
for c in qml6 /usr/lib/qt6/bin/qml6 qml /usr/lib/qt6/bin/qml; do
    if command -v "$c" >/dev/null 2>&1; then qml=$c; break; fi
done
[ -n "$qml" ] || { echo "ui-controls: no Qt Quick runtime (skipped)"; exit 0; }
case "$($qml --version 2>&1 | head -1)" in *"6."*) ;; *) echo "ui-controls: no Qt6 runtime (skipped)"; exit 0 ;; esac
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lerp-ui-controls.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM
ln -s "$ui" "$tmp/UI"
bad=0
for t in a11y avatar; do
    set +e
    out=$(env -u HYPRLAND_INSTANCE_SIGNATURE -u WAYLAND_DISPLAY QT_FORCE_STDERR_LOGGING=1 QT_QPA_PLATFORM=offscreen \
        QT_QUICK_BACKEND=software timeout 40 "$qml" -I "$tmp" -I "$root/tests/qml-stubs" "$root/tests/ui-controls-$t.qml" 2>&1)
    rc=$?
    set -e
    if [ "$rc" -ne 0 ] || printf '%s\n' "$out" | grep -q 'FAIL\|TypeError\|ReferenceError\|is not a type\|Unable to assign'; then
        echo "ui-controls: $t failed (rc=$rc)"; printf '%s\n' "$out" | head -15; bad=1
    fi
done
[ "$bad" -eq 0 ] || exit 1
echo "ui-controls: ok"
