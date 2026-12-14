#!/bin/sh
# Offscreen behaviour test for services/MenuService.qml.
#
# Copies the real service beside fake Settings/Paths/AppHelpers/DesktopEntries/
# DesktopToolsService/Plugins/Audio/Notification/Switcher modules and recording
# Quickshell stubs, then runs qml6/Qt Quick offscreen. No Wayland session, no
# shell, no Hyprland socket, no desktop entry and no real command is touched.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
repo_root=$(CDPATH='' cd -- "$root/../../.." && pwd)
core_dir=${LERP_CORE_DIR:-$repo_root/../core}
core_qml="$core_dir/qml/Lerp/Core"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lerp-backend-menu.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM
app="$tmp/app"

mkdir -p "$app/LerpTestServices/lib" "$tmp/root/config" "$tmp/root/cache"
cp -R "$root/tests/qml-stubs-backend-shared/." "$app/"
cp -R "$root/tests/qml-stubs-backend-menu/." "$app/"
cp "$core_qml/MenuService.qml" "$app/LerpTestServices/MenuService.qml"
[ -f "$app/ui/I18n.js" ] && cp "$app/ui/I18n.js" "$app/LerpTestServices/lib/I18n.js"
sed "s|__LERP_TEST_ROOT__|$tmp/root|g" \
    "$app/LerpTestServices/Paths.qml" > "$tmp/Paths.qml"
mv "$tmp/Paths.qml" "$app/LerpTestServices/Paths.qml"
cp "$root/tests/backend-menu-smoke.qml" "$app/backend-menu-smoke.qml"

qml=""
for c in qml6 /usr/lib/qt6/bin/qml6 qml /usr/lib/qt6/bin/qml; do
    if command -v "$c" >/dev/null 2>&1; then qml=$c; break; fi
done
[ -n "$qml" ] || { echo "backend-menu: no Qt Quick runtime (skipped)"; exit 0; }
case "$(QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$qml" --version 2>&1 | head -1)" in
    *"6."*) ;;
    *) echo "backend-menu: no Qt6 runtime (skipped)"; exit 0 ;;
esac

log="$tmp/backend-menu.log"
if QT_ASSUME_STDERR_HAS_CONSOLE=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
     QML_IMPORT_PATH="$app:$core_dir/qml" timeout 60 "$qml" -I "$app" -I "$core_dir/qml" \
     "$app/backend-menu-smoke.qml" >"$log" 2>&1; then
    if grep -Eq 'TypeError|ReferenceError|SyntaxError|is not defined|Unable to assign|Cannot assign|Cannot read property' "$log"; then
        cat "$log"
        echo "backend-menu: QML errors" >&2
        exit 1
    fi
    if ! grep -q '^qml: backend-menu: [0-9][0-9]* behaviour checks$' "$log"; then
        cat "$log"
        echo "backend-menu: no completion line" >&2
        exit 1
    fi
    sed -n 's/^qml: \(backend-menu:.*\)/  \1/p' "$log"
    echo "backend-menu: ok"
else
    cat "$log"
    echo "backend-menu: FAILED" >&2
    exit 1
fi
