#!/bin/sh
# Offscreen behaviour smoke for services/AppHelpers.qml. The real singleton is
# copied beside recording Quickshell/DesktopEntries stubs; no shell process,
# icon theme, desktop file or Wayland session is used.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
repo_root=$(CDPATH='' cd -- "$root/../../.." && pwd)
core_dir=${LERP_CORE_DIR:-$repo_root/../core}
core_qml="$core_dir/qml/Lerp/Core"
tmp=$(mktemp -d "/tmp/lerp-backend-app-helpers.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM
# A space and a non-ASCII character in the import root make logoPath prove it
# decodes the resolved file URL. The asset does not need to exist.
app="$tmp/lerp app café"
mkdir -p "$app"
cp -R "$root/tests/qml-stubs-backend-app-helpers/." "$app/"
cp "$core_qml/AppHelpers.qml" "$app/LerpAppHelpers/"
cp "$root/tests/backend-app-helpers-smoke.qml" "$app/"

qml=""
for c in qml6 /usr/lib/qt6/bin/qml6 qml /usr/lib/qt6/bin/qml; do
    if command -v "$c" >/dev/null 2>&1; then qml=$c; break; fi
done
[ -n "$qml" ] || { echo "backend-app-helpers: no Qt Quick runtime (skipped)"; exit 0; }
case "$(QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$qml" --version 2>&1 | head -1)" in
  *"6."*) ;;
  *) echo "backend-app-helpers: no Qt6 runtime (skipped)"; exit 0 ;;
esac

log="$app/backend-app-helpers.log"
if QT_ASSUME_STDERR_HAS_CONSOLE=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
     QML_IMPORT_PATH="$app:$core_dir/qml" timeout 30 "$qml" -I "$app" -I "$core_dir/qml" \
     "$app/backend-app-helpers-smoke.qml" >"$log" 2>&1; then
    sed -n 's/^qml: \(backend-app-helpers:.*\)/  \1/p' "$log"
    if grep -Eq 'TypeError|ReferenceError|SyntaxError|is not defined|is not a function|Cannot read property|Cannot call method|backend-app-helpers: FAIL' "$log"; then
        cat "$log"
        echo "backend-app-helpers: FAILED (QML error or failed assertion)" >&2
        exit 1
    fi
    echo "backend-app-helpers: ok"
else
    cat "$log"
    echo "backend-app-helpers: FAILED" >&2
    exit 1
fi
