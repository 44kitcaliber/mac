#!/bin/sh
# Offscreen behaviour test for services/WallpaperService.qml.
#
# Copies the real service into a temporary LerpTestServices module beside fake
# Settings/Paths, Quickshell env/Scope/Timer, Process/StdioCollector and IPC
# stubs, then runs the smoke with qml6/Qt Quick offscreen. No awww, mpvpaper,
# shell, compositor, settings process or Wayland session is used.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
repo_root=$(CDPATH='' cd -- "$root/../../.." && pwd)
core_dir=${LERP_CORE_DIR:-$repo_root/../core}
core_qml="$core_dir/qml/Lerp/Core"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lerp-backend-wallpaper.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM

qml=""
for c in qml6 /usr/lib/qt6/bin/qml6 qml /usr/lib/qt6/bin/qml; do
    if command -v "$c" >/dev/null 2>&1; then qml=$c; break; fi
done
[ -n "$qml" ] || { echo "backend-wallpaper: no Qt Quick runtime (skipped)"; exit 0; }
case "$(QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$qml" --version 2>&1 | head -1)" in
    *"6."*) ;;
    *) echo "backend-wallpaper: no Qt6 runtime (skipped)"; exit 0 ;;
esac

app="$tmp/app"
cp -R "$root/tests/qml-stubs-backend-wallpaper/." "$app/"
mkdir -p "$app/LerpTestServices/lib" "$app/ui" "$app/config/lerp"
# FileView is in-memory in the title-bar harness; the wallpaper service only
# asks Paths for the helper, so this path is an assertion value, not a file.
sed "s|__LERP_TEST_CONFIG_DIR__|$tmp/config|g" \
    "$app/LerpTestServices/Paths.qml" > "$app/Paths.tmp"
mv "$app/Paths.tmp" "$app/LerpTestServices/Paths.qml"
cp "$core_qml/lib/I18n.js" "$core_qml/lib/SettingsSig.js" "$app/LerpTestServices/lib/"
cp -R "$core_qml/lib/lang" "$app/LerpTestServices/lib/"
cp "$core_qml/WallpaperService.qml" "$app/LerpTestServices/WallpaperService.qml"
cp "$root/tests/backend-wallpaper-smoke.qml" "$app/"

log="$app/backend-wallpaper.log"
status=0
QT_ASSUME_STDERR_HAS_CONSOLE=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
  QML_IMPORT_PATH="$app:$core_dir/qml" timeout 60 "$qml" -I "$app" -I "$core_dir/qml" \
  "$app/backend-wallpaper-smoke.qml" >"$log" 2>&1 || status=$?

# A QML handler that throws is logged but does not change the process exit
# code. Treat any uncaught runtime error as a failure even on exit 0.
errors=$(grep -nE '(TypeError|ReferenceError|SyntaxError|RangeError):|is not a function|is not defined|Cannot (call|read|assign)|undefined is not an object|Unable to assign' "$log" || true)
if [ -n "$errors" ]; then
    cat "$log"
    echo "backend-wallpaper: QML runtime errors detected" >&2
    printf '%s\n' "$errors" >&2
    exit 1
fi
if [ "$status" -ne 0 ]; then
    cat "$log"
    echo "backend-wallpaper: FAILED" >&2
    exit 1
fi
sed -n 's/^qml: \(backend-wallpaper:.*\)/  \1/p' "$log"
echo "backend-wallpaper: ok"
