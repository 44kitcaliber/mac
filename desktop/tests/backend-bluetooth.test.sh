#!/bin/sh
# Offscreen behaviour suite for services/BluetoothService.qml.
#
# Copies the real service and the fake Quickshell.Bluetooth module into a
# temporary import tree, then runs the smoke with no Wayland, Quickshell shell,
# D-Bus, BlueZ or live adapter. Assertions are in the QML smoke; this runner
# only prepares the tree and reports pass/fail.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
repo_root=$(CDPATH='' cd -- "$root/../../.." && pwd)
core_dir=${LERP_CORE_DIR:-$repo_root/../core}
core_qml="$core_dir/qml/Lerp/Core"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lerp-backend-bluetooth.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM

stubs="$root/tests/qml-stubs-backend-bluetooth"

qml=""
for c in qml6 /usr/lib/qt6/bin/qml6 qml /usr/lib/qt6/bin/qml; do
    if command -v "$c" >/dev/null 2>&1; then qml=$c; break; fi
done
[ -n "$qml" ] || { echo "backend-bluetooth: skipped (no qml runtime)"; exit 0; }
case "$(QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$qml" --version 2>&1 | head -1)" in
  *"6."*) ;;
  *) echo "backend-bluetooth: skipped (no Qt6 qml runtime)"; exit 0 ;;
esac

mkdir -p "$tmp/services" "$tmp/tests"
cp -R "$stubs/." "$tmp/"
cp "$core_qml/BluetoothService.qml" "$tmp/services/"
printf 'singleton BluetoothService 1.0 BluetoothService.qml\n' >"$tmp/services/qmldir"
cp "$root/tests/backend-bluetooth-smoke.qml" "$tmp/tests/"

log="$tmp/backend-bluetooth.log"
if QT_ASSUME_STDERR_HAS_CONSOLE=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
     QML_IMPORT_PATH="$tmp:$core_dir/qml" timeout 90 "$qml" -I "$tmp" -I "$core_dir/qml" \
     "$tmp/tests/backend-bluetooth-smoke.qml" >"$log" 2>&1; then
    if ! grep -q '^qml: backend-bluetooth: ok$' "$log"; then
        cat "$log"
        echo "backend-bluetooth: FAILED (smoke exited without its ok line)" >&2
        exit 1
    fi
    echo "backend-bluetooth: ok"
else
    cat "$log"
    echo "backend-bluetooth: FAILED" >&2
    exit 1
fi
