#!/bin/sh
# Offscreen behaviour test for services/TitleBars.qml.
#
# Copies the real service into a temporary LerpTestServices module beside fake
# Settings/Paths and a temp config home, then runs the smoke with a fake
# Hyprland socket client, FileView and manual clock. No compositor, plugin,
# shell, qs process or real config file is used.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
repo_root=$(CDPATH='' cd -- "$root/../../.." && pwd)
core_dir=${LERP_CORE_DIR:-$repo_root/../core}
core_qml="$core_dir/qml/Lerp/Core"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lerp-backend-titlebars.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM

qml=""
for c in qml6 /usr/lib/qt6/bin/qml6 qml /usr/lib/qt6/bin/qml; do
    if command -v "$c" >/dev/null 2>&1; then qml=$c; break; fi
done
[ -n "$qml" ] || { echo "backend-titlebars: no Qt Quick runtime (skipped)"; exit 0; }
case "$(QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$qml" --version 2>&1 | head -1)" in
    *"6."*) ;;
    *) echo "backend-titlebars: no Qt6 runtime (skipped)"; exit 0 ;;
esac

app="$tmp/app"
cp -R "$root/tests/qml-stubs-backend-titlebars/." "$app/"
mkdir -p "$app/config/lerp"
sed "s|__LERP_TEST_CONFIG_DIR__|$tmp/config|g" \
    "$app/LerpTestServices/Paths.qml" > "$app/Paths.tmp"
mv "$app/Paths.tmp" "$app/LerpTestServices/Paths.qml"
cp "$core_qml/TitleBars.qml" "$app/LerpTestServices/TitleBars.qml"
cp "$root/tests/backend-titlebars-smoke.qml" "$app/"

log="$app/backend-titlebars.log"
status=0
QT_ASSUME_STDERR_HAS_CONSOLE=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
  QML_IMPORT_PATH="$app:$core_dir/qml" timeout 30 "$qml" -I "$app" -I "$core_dir/qml" \
  "$app/backend-titlebars-smoke.qml" >"$log" 2>&1 || status=$?

# A QML handler that throws is logged but does not change the process exit
# code. Treat any uncaught runtime error as a failure even on exit 0.
errors=$(grep -nE '(TypeError|ReferenceError|SyntaxError|RangeError):|is not a function|is not defined|Cannot (call|read|assign)|undefined is not an object|Unable to assign' "$log" || true)
if [ -n "$errors" ]; then
    cat "$log"
    echo "backend-titlebars: QML runtime errors detected" >&2
    printf '%s\n' "$errors" >&2
    exit 1
fi
if [ "$status" -ne 0 ]; then
    cat "$log"
    echo "backend-titlebars: FAILED" >&2
    exit 1
fi
sed -n 's/^qml: \(backend-titlebars:.*\)/  \1/p' "$log"
echo "backend-titlebars: ok"
