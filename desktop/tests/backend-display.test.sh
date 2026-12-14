#!/bin/sh
# Offscreen behaviour test for services/DisplayService.qml.
#
# Copies the real service into a temporary module beside the fake Hyprland,
# FileView and clock stubs, then runs the smoke with qml6/Qt Quick offscreen.
# No Wayland session, no Quickshell shell and no real displays.json are used.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
repo_root=$(CDPATH='' cd -- "$root/../../.." && pwd)
core_dir=${LERP_CORE_DIR:-$repo_root/../core}
core_qml="$core_dir/qml/Lerp/Core"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lerp-backend-display.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM

qml=""
for c in qml6 /usr/lib/qt6/bin/qml6 qml /usr/lib/qt6/bin/qml; do
    if command -v "$c" >/dev/null 2>&1; then qml=$c; break; fi
done
[ -n "$qml" ] || { echo "backend-display: no Qt Quick runtime (skipped)"; exit 0; }
case "$(QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$qml" --version 2>&1 | head -1)" in
    *"6."*) ;;
    *) echo "backend-display: no Qt6 runtime (skipped)"; exit 0 ;;
esac

stubs="$root/tests/qml-stubs-backend-display"
cp -R "$stubs" "$tmp/stubs"
mkdir -p "$tmp/config/lerp"
# FileView is the in-memory fake, so the path is only an identifier; keep it
# unique per run so two test processes cannot share the same fake key.
sed "s|__LERP_TEST_CONFIG_DIR__|$tmp/config|g" \
    "$tmp/stubs/LerpTestServices/Paths.qml" > "$tmp/Paths.qml"
mv "$tmp/Paths.qml" "$tmp/stubs/LerpTestServices/Paths.qml"
cp "$core_qml/DisplayService.qml" "$tmp/stubs/LerpTestServices/DisplayService.qml"
cp "$root/tests/backend-display-smoke.qml" "$tmp/backend-display-smoke.qml"

log="$tmp/backend-display.log"
if QT_ASSUME_STDERR_HAS_CONSOLE=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
     QML_IMPORT_PATH="$tmp/stubs:$core_dir/qml" timeout 60 "$qml" -I "$tmp/stubs" -I "$core_dir/qml" \
     "$tmp/backend-display-smoke.qml" >"$log" 2>&1; then
    sed -n 's/^qml: \(backend-display:.*\)/  \1/p' "$log"
    echo "backend-display: ok"
else
    cat "$log"
    echo "backend-display: FAILED" >&2
    exit 1
fi
