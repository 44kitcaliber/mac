#!/bin/sh
# Offscreen behaviour test for services/ClipboardService.qml.
#
# Copies the real service beside fake Process/StdioCollector/Settings/Paths/
# AppHelpers/ToplevelManager modules, an identity I18n and a five-field
# EmojiData fixture, then runs qml6/Qt Quick offscreen. No cliphist, wl-paste,
# wl-copy, fc-match, xdg-open, real clipboard, emoji dataset or Wayland
# session is touched.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
repo_root=$(CDPATH='' cd -- "$root/../../.." && pwd)
core_dir=${LERP_CORE_DIR:-$repo_root/../core}
core_qml="$core_dir/qml/Lerp/Core"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lerp-backend-clipboard.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM
app="$tmp/app"

mkdir -p "$app/LerpTestServices/lib" "$tmp/root dir/config" "$tmp/root dir/cache"
cp -R "$root/tests/qml-stubs-backend-shared/." "$app/"
cp -R "$root/tests/qml-stubs-backend-clipboard/." "$app/"
cp "$core_qml/ClipboardService.qml" "$tmp/ClipboardService.qml"
# The harness shadows QtQuick with a Timer-only module, so the service's
# Component.onCompleted needs the explicit QtQml import that the real QtQuick
# module provides implicitly. This is a stub-module limitation, not a service
# change: the copy is otherwise byte-for-byte the production file.
{
    sed -n '1p' "$tmp/ClipboardService.qml"
    echo 'import QtQml'
    sed -n '2,$p' "$tmp/ClipboardService.qml"
} > "$app/LerpTestServices/ClipboardService.qml"
cp "$root/tests/qml-stubs-backend-clipboard/EmojiData.js" "$app/LerpTestServices/lib/EmojiData.js"
[ -f "$app/ui/I18n.js" ] && cp "$app/ui/I18n.js" "$app/LerpTestServices/lib/I18n.js"
sed "s|__LERP_TEST_ROOT__|$tmp/root dir|g" \
    "$app/LerpTestServices/Paths.qml" > "$tmp/Paths.qml"
mv "$tmp/Paths.qml" "$app/LerpTestServices/Paths.qml"
cp "$root/tests/backend-clipboard-smoke.qml" "$app/backend-clipboard-smoke.qml"

qml=""
for c in qml6 /usr/lib/qt6/bin/qml6 qml /usr/lib/qt6/bin/qml; do
    if command -v "$c" >/dev/null 2>&1; then qml=$c; break; fi
done
[ -n "$qml" ] || { echo "backend-clipboard: no Qt Quick runtime (skipped)"; exit 0; }
case "$(QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$qml" --version 2>&1 | head -1)" in
    *"6."*) ;;
    *) echo "backend-clipboard: no Qt6 runtime (skipped)"; exit 0 ;;
esac

log="$tmp/backend-clipboard.log"
if QT_ASSUME_STDERR_HAS_CONSOLE=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
     QML_IMPORT_PATH="$app:$core_dir/qml" timeout 60 "$qml" -I "$app" -I "$core_dir/qml" \
     "$app/backend-clipboard-smoke.qml" >"$log" 2>&1; then
    if grep -Eq 'TypeError|ReferenceError|SyntaxError|is not defined|Unable to assign|Cannot assign|Cannot read property' "$log"; then
        cat "$log"
        echo "backend-clipboard: QML errors" >&2
        exit 1
    fi
    if ! grep -q '^qml: backend-clipboard: [0-9][0-9]* behaviour checks$' "$log"; then
        cat "$log"
        echo "backend-clipboard: no completion line" >&2
        exit 1
    fi
    sed -n 's/^qml: \(backend-clipboard:.*\)/  \1/p' "$log"
    echo "backend-clipboard: ok"
else
    cat "$log"
    echo "backend-clipboard: FAILED" >&2
    exit 1
fi
