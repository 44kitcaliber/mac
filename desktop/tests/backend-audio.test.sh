#!/bin/sh
# Offscreen behaviour smoke for services/AudioService.qml against the fake
# PipeWire module. No Wayland, no Quickshell shell, no PipeWire.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
repo_root=$(CDPATH='' cd -- "$root/../../.." && pwd)
core_dir=${LERP_CORE_DIR:-$repo_root/../core}
core_qml="$core_dir/qml/Lerp/Core"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lerp-backend-audio.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM
app="$tmp/app"
mkdir -p "$app/services"
cp -R "$root/tests/qml-stubs-backend-audio/." "$app/"
cp "$core_qml/AudioService.qml" "$app/services/"
cp "$root/tests/backend-audio-smoke.qml" "$app/"

qml=""
for c in qml6 /usr/lib/qt6/bin/qml6 qml /usr/lib/qt6/bin/qml; do
    if command -v "$c" >/dev/null 2>&1; then qml=$c; break; fi
done
[ -n "$qml" ] || { echo "backend-audio: no Qt Quick runtime (skipped)"; exit 0; }
case "$(QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$qml" --version 2>&1 | head -1)" in
  *"6."*) ;;
  *) echo "backend-audio: no Qt6 runtime (skipped)"; exit 0 ;;
esac

log="$app/backend-audio.log"
if QT_ASSUME_STDERR_HAS_CONSOLE=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
     QML_IMPORT_PATH="$app:$core_dir/qml" timeout 30 "$qml" -I "$app" -I "$core_dir/qml" \
     "$app/backend-audio-smoke.qml" >"$log" 2>&1; then
    sed -n 's/^qml: \(backend-audio:.*\)/  \1/p' "$log"
    echo "backend-audio: ok"
else
    cat "$log"
    echo "backend-audio: FAILED" >&2
    exit 1
fi
