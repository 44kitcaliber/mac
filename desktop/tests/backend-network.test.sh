#!/bin/sh
# Offscreen behaviour smoke for services/NetworkService.qml against the fake
# Networking module, manual clock and fake ip process. No NetworkManager,
# nmcli, shell or Wayland.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
repo_root=$(CDPATH='' cd -- "$root/../../.." && pwd)
core_dir=${LERP_CORE_DIR:-$repo_root/../core}
core_qml="$core_dir/qml/Lerp/Core"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lerp-backend-network.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM
app="$tmp/app"
mkdir -p "$app/services"
cp -R "$root/tests/qml-stubs-backend-network/." "$app/"
cp "$core_qml/NetworkService.qml" "$app/services/"
cp "$root/tests/backend-network-smoke.qml" "$app/"

qml=""
for c in qml6 /usr/lib/qt6/bin/qml6 qml /usr/lib/qt6/bin/qml; do
    if command -v "$c" >/dev/null 2>&1; then qml=$c; break; fi
done
[ -n "$qml" ] || { echo "backend-network: no Qt Quick runtime (skipped)"; exit 0; }
case "$(QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$qml" --version 2>&1 | head -1)" in
  *"6."*) ;;
  *) echo "backend-network: no Qt6 runtime (skipped)"; exit 0 ;;
esac

log="$app/backend-network.log"
status=0
QT_ASSUME_STDERR_HAS_CONSOLE=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
  QML_IMPORT_PATH="$app:$core_dir/qml" timeout 30 "$qml" -I "$app" -I "$core_dir/qml" \
  "$app/backend-network-smoke.qml" >"$log" 2>&1 || status=$?

# A QML handler that throws is logged but does not change the process exit
# code. Treat any uncaught QML runtime error as a failure even on exit 0, so
# the suite cannot silently hide broken service handlers.
# NetworkService must make this check pass without weakening it.
errors=$(grep -nE '(TypeError|ReferenceError|SyntaxError|RangeError):|is not a function|is not defined|Cannot (call|read|assign)|undefined is not an object|Unable to assign' "$log" || true)
if [ -n "$errors" ]; then
    cat "$log"
    echo "backend-network: QML runtime errors detected" >&2
    printf '%s\n' "$errors" >&2
    exit 1
fi
if [ "$status" -ne 0 ]; then
    cat "$log"
    echo "backend-network: FAILED" >&2
    exit 1
fi
sed -n 's/^qml: \(backend-network:.*\)/  \1/p' "$log"
echo "backend-network: ok"
