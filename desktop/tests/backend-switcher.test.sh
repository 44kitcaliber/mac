#!/bin/sh
# Offscreen behaviour test for services/SwitcherService.qml.
#
# Copies the real service beside fake Timer/ToplevelManager/Hyprland/AppHelpers
# modules and runs qml6/Qt Quick offscreen. No Wayland session, compositor,
# shell, IPC socket or global shortcut is used.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
repo_root=$(CDPATH='' cd -- "$root/../../.." && pwd)
core_dir=${LERP_CORE_DIR:-$repo_root/../core}
core_qml="$core_dir/qml/Lerp/Core"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lerp-backend-switcher.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM
app="$tmp/app"

mkdir -p "$app" "$tmp/root/config" "$tmp/root/cache"
cp -R "$root/tests/qml-stubs-backend-shared/." "$app/"
cp -R "$root/tests/qml-stubs-backend-switcher/." "$app/"
cp "$core_qml/SwitcherService.qml" "$app/LerpTestServices/SwitcherService.qml"
sed "s|__LERP_TEST_ROOT__|$tmp/root|g" \
    "$app/LerpTestServices/Paths.qml" > "$tmp/Paths.qml"
mv "$tmp/Paths.qml" "$app/LerpTestServices/Paths.qml"
cp "$root/tests/backend-switcher-smoke.qml" "$app/backend-switcher-smoke.qml"

qml=""
for c in qml6 /usr/lib/qt6/bin/qml6 qml /usr/lib/qt6/bin/qml; do
    if command -v "$c" >/dev/null 2>&1; then qml=$c; break; fi
done
[ -n "$qml" ] || { echo "backend-switcher: no Qt Quick runtime (skipped)"; exit 0; }
case "$(QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$qml" --version 2>&1 | head -1)" in
    *"6."*) ;;
    *) echo "backend-switcher: no Qt6 runtime (skipped)"; exit 0 ;;
esac

log="$tmp/backend-switcher.log"
if QT_ASSUME_STDERR_HAS_CONSOLE=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
     QML_IMPORT_PATH="$app:$core_dir/qml" timeout 60 "$qml" -I "$app" -I "$core_dir/qml" \
     "$app/backend-switcher-smoke.qml" >"$log" 2>&1; then
    if grep -Eq 'TypeError|ReferenceError|SyntaxError|is not defined|Unable to assign|Cannot assign|Cannot read property' "$log"; then
        cat "$log"
        echo "backend-switcher: QML errors" >&2
        exit 1
    fi
    if ! grep -q '^qml: backend-switcher: [0-9][0-9]* behaviour checks$' "$log"; then
        cat "$log"
        echo "backend-switcher: no completion line" >&2
        exit 1
    fi
    sed -n 's/^qml: \(backend-switcher:.*\)/  \1/p' "$log"
    echo "backend-switcher: ok"
else
    cat "$log"
    echo "backend-switcher: FAILED" >&2
    exit 1
fi
