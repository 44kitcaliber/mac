#!/bin/sh
# Offscreen behaviour suite for services/MediaKeys.qml.
#
# Copies the real singleton beside the fake Quickshell/MPRIS module into a
# temporary import tree, then runs the smoke with Qt Quick offscreen. No
# Wayland session, Quickshell shell, D-Bus, MPRIS player or compositor is
# started. The QML smoke owns the assertions; this runner prepares the tree
# and reports pass/fail.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
repo_root=$(CDPATH='' cd -- "$root/../../.." && pwd)
core_dir=${LERP_CORE_DIR:-$repo_root/../core}
core_qml="$core_dir/qml/Lerp/Core"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lerp-backend-media-keys.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM
app="$tmp/app"
mkdir -p "$app/LerpTestServices"
cp -R "$root/tests/qml-stubs-backend-media-keys/." "$app/"
cp "$core_qml/MediaKeys.qml" "$app/LerpTestServices/MediaKeys.qml"
cp "$root/tests/backend-media-keys-smoke.qml" "$app/"

qml=""
for c in qml6 /usr/lib/qt6/bin/qml6 qml /usr/lib/qt6/bin/qml; do
    if command -v "$c" >/dev/null 2>&1; then qml=$c; break; fi
done
[ -n "$qml" ] || { echo "backend-media-keys: skipped (no qml runtime)"; exit 0; }
case "$(QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$qml" --version 2>&1 | head -1)" in
  *"6."*) ;;
  *) echo "backend-media-keys: skipped (no Qt6 qml runtime)"; exit 0 ;;
esac

log="$app/backend-media-keys.log"
if QT_ASSUME_STDERR_HAS_CONSOLE=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
     QML_IMPORT_PATH="$app:$core_dir/qml" timeout 60 "$qml" -I "$app" -I "$core_dir/qml" \
     "$app/backend-media-keys-smoke.qml" >"$log" 2>&1; then
    if grep -Eq 'TypeError|ReferenceError|SyntaxError|is not defined|Unable to assign|Cannot assign' "$log"; then
        cat "$log"
        echo "backend-media-keys: QML errors" >&2
        exit 1
    fi
    if ! grep -q '^qml: backend-media-keys: ok$' "$log"; then
        cat "$log"
        echo "backend-media-keys: FAILED (smoke exited without its ok line)" >&2
        exit 1
    fi
    echo "backend-media-keys: ok"
else
    cat "$log"
    echo "backend-media-keys: FAILED" >&2
    exit 1
fi
