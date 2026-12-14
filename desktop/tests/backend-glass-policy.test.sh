#!/bin/sh
# Offscreen behaviour smoke for services/GlassPolicy.qml. The real singleton is
# copied beside recording Hyprland/Settings stubs; no compositor socket, shell,
# Settings store or Wayland session is used.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
repo_root=$(CDPATH='' cd -- "$root/../../.." && pwd)
core_dir=${LERP_CORE_DIR:-$repo_root/../core}
core_qml="$core_dir/qml/Lerp/Core"
tmp=$(mktemp -d "/tmp/lerp-backend-glass-policy.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM
cp -R "$root/tests/qml-stubs-backend-glass-policy/." "$tmp/"
cp "$core_qml/GlassPolicy.qml" "$tmp/LerpTestServices/"
cp "$root/tests/backend-glass-policy-smoke.qml" "$tmp/"

qml=""
for c in qml6 /usr/lib/qt6/bin/qml6 qml /usr/lib/qt6/bin/qml; do
    if command -v "$c" >/dev/null 2>&1; then qml=$c; break; fi
done
[ -n "$qml" ] || { echo "backend-glass-policy: no Qt Quick runtime (skipped)"; exit 0; }
case "$(QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$qml" --version 2>&1 | head -1)" in
  *"6."*) ;;
  *) echo "backend-glass-policy: no Qt6 runtime (skipped)"; exit 0 ;;
esac

log="$tmp/backend-glass-policy.log"
if QT_ASSUME_STDERR_HAS_CONSOLE=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
     QML_IMPORT_PATH="$tmp:$core_dir/qml" timeout 30 "$qml" -I "$tmp" -I "$core_dir/qml" \
     "$tmp/backend-glass-policy-smoke.qml" >"$log" 2>&1; then
    sed -n 's/^qml: \(backend-glass-policy:.*\)/  \1/p' "$log"
    if grep -Eq 'TypeError|ReferenceError|SyntaxError|is not defined|is not a function|Cannot read property|Cannot call method|backend-glass-policy: FAIL' "$log"; then
        cat "$log"
        echo "backend-glass-policy: FAILED (QML error or failed assertion)" >&2
        exit 1
    fi
    echo "backend-glass-policy: ok"
else
    cat "$log"
    echo "backend-glass-policy: FAILED" >&2
    exit 1
fi
