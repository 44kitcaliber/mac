#!/bin/sh
# Offscreen behaviour test for services/DesktopLayout.qml + DesktopLayout.js.
#
# Copies the real adapter and module into a temporary LerpTestLayout module,
# beside fake QtQuick timers, Quickshell screens, FileView and Settings/Paths.
# No Wayland session, no Quickshell shell and no real desktop.json are used.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
repo_root=$(CDPATH='' cd -- "$root/../../.." && pwd)
core_dir=${LERP_CORE_DIR:-$repo_root/../core}
core_qml="$core_dir/qml/Lerp/Core"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lerp-backend-desktop-layout.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM
app="$tmp/app"

mkdir -p "$app/LerpTestLayout" "$tmp/config/lerp"
cp -R "$root/tests/qml-stubs-backend-desktop-layout/." "$app/"
# The harness shadows QtQuick with a Timer-only module, so the copied adapter
# needs QtQml spelled out for its QtObject root. The repository file is not
# edited.
awk '{ print } /^pragma Singleton$/ && !done { print "import QtQml"; done = 1 }' \
    "$core_qml/DesktopLayout.qml" > "$app/LerpTestLayout/DesktopLayout.qml"
cp "$core_qml/DesktopLayout.js" "$app/LerpTestLayout/DesktopLayout.js"
cp "$core_qml/DesktopLayout.js" "$app/DesktopLayout.js"
sed "s|__LERP_TEST_CONFIG_DIR__|$tmp/config|g" \
    "$app/LerpTestServices/Paths.qml" > "$tmp/Paths.qml"
mv "$tmp/Paths.qml" "$app/LerpTestServices/Paths.qml"
cp "$root/tests/backend-desktop-layout-smoke.qml" "$app/"

qml=""
for c in qml6 /usr/lib/qt6/bin/qml6 qml /usr/lib/qt6/bin/qml; do
    if command -v "$c" >/dev/null 2>&1; then qml=$c; break; fi
done
[ -n "$qml" ] || { echo "backend-desktop-layout: no Qt Quick runtime (skipped)"; exit 0; }
case "$(QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$qml" --version 2>&1 | head -1)" in
    *"6."*) ;;
    *) echo "backend-desktop-layout: no Qt6 runtime (skipped)"; exit 0 ;;
esac

log="$tmp/backend-desktop-layout.log"
if QT_ASSUME_STDERR_HAS_CONSOLE=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
     QML_IMPORT_PATH="$app:$core_dir/qml" timeout 60 "$qml" -I "$app" -I "$core_dir/qml" \
     "$app/backend-desktop-layout-smoke.qml" >"$log" 2>&1; then
    if grep -Eq 'TypeError|ReferenceError|SyntaxError|is not defined|Unable to assign|Cannot assign' "$log"; then
        cat "$log"
        echo "backend-desktop-layout: QML errors" >&2
        exit 1
    fi
    sed -n 's/^qml: \(backend-desktop-layout:.*\)/  \1/p' "$log"
    echo "backend-desktop-layout: ok"
else
    cat "$log"
    echo "backend-desktop-layout: FAILED" >&2
    exit 1
fi
