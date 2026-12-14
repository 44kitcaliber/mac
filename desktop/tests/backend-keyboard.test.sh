#!/bin/sh
# Offscreen behaviour test for services/KeyboardLayoutService.qml.
#
# Copies the real service beside fake Hyprland/request/clock stubs and runs the
# smoke with qml6/Qt Quick offscreen. No Wayland, no Quickshell shell and no
# compositor request socket.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
repo_root=$(CDPATH='' cd -- "$root/../../.." && pwd)
core_dir=${LERP_CORE_DIR:-$repo_root/../core}
core_qml="$core_dir/qml/Lerp/Core"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lerp-backend-keyboard.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM
app="$tmp/app"
mkdir -p "$app/LerpTestServices"
cp -R "$root/tests/qml-stubs-backend-keyboard/." "$app/"
# The harness shadows QtQuick with a Timer-only module. QtQml is a dependency
# of the real QtQuick module; spell out the import in the temp copy so
# Connections still resolves. The production service is not edited.
awk '{ print } /^pragma Singleton$/ && !done { print "import QtQml"; done = 1 }' \
    "$core_qml/KeyboardLayoutService.qml" > "$app/LerpTestServices/KeyboardLayoutService.qml"
cp "$root/tests/backend-keyboard-smoke.qml" "$app/"

qml=""
for c in qml6 /usr/lib/qt6/bin/qml6 qml /usr/lib/qt6/bin/qml; do
    if command -v "$c" >/dev/null 2>&1; then qml=$c; break; fi
done
[ -n "$qml" ] || { echo "backend-keyboard: no Qt Quick runtime (skipped)"; exit 0; }
case "$(QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$qml" --version 2>&1 | head -1)" in
  *"6."*) ;;
  *) echo "backend-keyboard: no Qt6 runtime (skipped)"; exit 0 ;;
esac

log="$app/backend-keyboard.log"
if QT_ASSUME_STDERR_HAS_CONSOLE=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
     QML_IMPORT_PATH="$app:$core_dir/qml" timeout 30 "$qml" -I "$app" -I "$core_dir/qml" \
     "$app/backend-keyboard-smoke.qml" >"$log" 2>&1; then
    if grep -Eq 'TypeError|ReferenceError|SyntaxError|is not defined|Unable to assign|Cannot assign' "$log"; then
        cat "$log"
        echo "backend-keyboard: QML errors" >&2
        exit 1
    fi
    sed -n 's/^qml: \(backend-keyboard:.*\)/  \1/p' "$log"
    echo "backend-keyboard: ok"
else
    cat "$log"
    echo "backend-keyboard: FAILED" >&2
    exit 1
fi
