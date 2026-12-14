#!/bin/sh
# Offscreen behaviour test for services/ToneService.qml.
#
# Copies the real service and components/ToneMap.js beside fake Settings,
# display, notification, Process and clock stubs, then runs qml6 offscreen.
# No grim, tone.sh, audio, Wayland or Quickshell shell is started.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
repo_root=$(CDPATH='' cd -- "$root/../../.." && pwd)
core_dir=${LERP_CORE_DIR:-$repo_root/../core}
core_qml="$core_dir/qml/Lerp/Core"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lerp-backend-tone.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM
app="$tmp/app"
mkdir -p "$app/LerpTestServices/lib" "$app/components"
cp -R "$root/tests/qml-stubs-backend-tone/." "$app/"
# The harness shadows QtQuick with a Timer-only module. QtQml is a dependency
# of the real QtQuick module; spell out the import in the temp copy so
# Connections still resolves. The production service is not edited.
awk '{ print } /^pragma Singleton$/ && !done { print "import QtQml"; done = 1 }' \
    "$core_qml/ToneService.qml" > "$app/LerpTestServices/ToneService.qml"
cp "$core_qml/lib/ToneMap.js" "$app/LerpTestServices/lib/"
cp "$root/tests/backend-tone-smoke.qml" "$app/"

qml=""
for c in qml6 /usr/lib/qt6/bin/qml6 qml /usr/lib/qt6/bin/qml; do
    if command -v "$c" >/dev/null 2>&1; then qml=$c; break; fi
done
[ -n "$qml" ] || { echo "backend-tone: no Qt Quick runtime (skipped)"; exit 0; }
case "$(QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$qml" --version 2>&1 | head -1)" in
  *"6."*) ;;
  *) echo "backend-tone: no Qt6 runtime (skipped)"; exit 0 ;;
esac

log="$app/backend-tone.log"
if QT_ASSUME_STDERR_HAS_CONSOLE=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
     QML_IMPORT_PATH="$app:$core_dir/qml" timeout 60 "$qml" -I "$app" -I "$core_dir/qml" \
     "$app/backend-tone-smoke.qml" >"$log" 2>&1; then
    if grep -Eq 'TypeError|ReferenceError|SyntaxError|is not defined|Unable to assign|Cannot assign' "$log"; then
        cat "$log"
        echo "backend-tone: QML errors" >&2
        exit 1
    fi
    sed -n 's/^qml: \(backend-tone:.*\)/  \1/p' "$log"
    echo "backend-tone: ok"
else
    cat "$log"
    echo "backend-tone: FAILED" >&2
    exit 1
fi
