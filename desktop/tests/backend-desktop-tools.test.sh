#!/bin/sh
# Offscreen behaviour test for services/DesktopToolsService.qml.
#
# Copies the real service beside fake Timer/Settings/Process/Hyprland/
# NotificationService/SystemInhibitor modules and runs qml6 offscreen. No
# fd/find/bash/hyprsunset, notification daemon, Wayland or shell is started.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
repo_root=$(CDPATH='' cd -- "$root/../../.." && pwd)
core_dir=${LERP_CORE_DIR:-$repo_root/../core}
core_qml="$core_dir/qml/Lerp/Core"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lerp-backend-desktop-tools.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM
app="$tmp/app"

mkdir -p "$app/LerpTestServices/lib" "$tmp/config/lerp"
cp -R "$root/tests/qml-stubs-backend-desktop-tools/." "$app/"
cp "$core_qml/DesktopToolsService.qml" "$app/LerpTestServices/DesktopToolsService.qml"
[ -f "$app/ui/I18n.js" ] && cp "$app/ui/I18n.js" "$app/LerpTestServices/lib/I18n.js"
sed "s|__LERP_TEST_CONFIG_DIR__|$tmp/config|g" \
    "$app/LerpTestServices/Paths.qml" > "$tmp/Paths.qml"
mv "$tmp/Paths.qml" "$app/LerpTestServices/Paths.qml"
cp "$root/tests/backend-desktop-tools-smoke.qml" "$app/"

qml=""
for c in qml6 /usr/lib/qt6/bin/qml6 qml /usr/lib/qt6/bin/qml; do
    if command -v "$c" >/dev/null 2>&1; then qml=$c; break; fi
done
[ -n "$qml" ] || { echo "backend-desktop-tools: no Qt Quick runtime (skipped)"; exit 0; }
case "$(QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$qml" --version 2>&1 | head -1)" in
    *"6."*) ;;
    *) echo "backend-desktop-tools: no Qt6 runtime (skipped)"; exit 0 ;;
esac

log="$tmp/backend-desktop-tools.log"
if QT_ASSUME_STDERR_HAS_CONSOLE=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
     QML_IMPORT_PATH="$app:$core_dir/qml" timeout 60 "$qml" -I "$app" -I "$core_dir/qml" \
     "$app/backend-desktop-tools-smoke.qml" >"$log" 2>&1; then
    if grep -Eq 'TypeError|ReferenceError|SyntaxError|is not defined|Unable to assign|Cannot assign' "$log"; then
        cat "$log"
        echo "backend-desktop-tools: QML errors" >&2
        exit 1
    fi
    sed -n 's/^qml: \(backend-desktop-tools:.*\)/  \1/p' "$log"
    echo "backend-desktop-tools: ok"
else
    cat "$log"
    echo "backend-desktop-tools: FAILED" >&2
    exit 1
fi
