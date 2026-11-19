#!/bin/sh
# Render Settings pages offscreen and save one PNG per route.
#
#   tools/capture.sh OUTDIR                 every route with a page
#   tools/capture.sh OUTDIR wifi,sound      only these routes
#
# It needs no compositor and never touches the live session: Quickshell runs
# with QT_QPA_PLATFORM=offscreen against a throwaway XDG_CONFIG_HOME (default
# settings), and the app grabs its own scene graph (settings/CaptureRunner.qml).
# Environment: CAPTURE_DPR (default 2), CAPTURE_CONFIG (a config.json to copy
# in instead of defaults), CAPTURE_SETTLE (ms per page, default 900).
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
repo=$(cd "$here/../../.." && pwd)
out=${1:?usage: tools/capture.sh OUTDIR [route,route...]}
routes=${2:-all}
mkdir -p "$out"
out=$(cd "$out" && pwd)

work=$(mktemp -d "${TMPDIR:-/tmp}/lerp-capture.XXXXXX")
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/qml" "$work/cfg/lerp" "$work/run"
chmod 700 "$work/run"
core=${LERP_CORE_DIR:-$repo/../core}
for m in SettingsCore LerpFiles LerpPlugins LerpMedia LerpSystem LerpSurface; do
    [ -d "$core/settings-core/build/qml/$m" ] && ln -s "$core/settings-core/build/qml/$m" "$work/qml/$m"
done
[ -d "$work/qml/SettingsCore" ] || { echo "capture: build settings-core first ($core/settings-core/build.sh)" >&2; exit 2; }
[ -d "$core/qml/LerpCore" ] && ln -s "$core/qml/LerpCore" "$work/qml/LerpCore"
ln -s "$repo/config/quickshell/Mac/ui" "$work/qml/UI"
[ -n "${CAPTURE_CONFIG:-}" ] && cp "$CAPTURE_CONFIG" "$work/cfg/lerp/config.json"

cat > "$work/screens.json" <<EOF
{ "screens": [ { "name": "capture", "x": 0, "y": 0, "width": 1920, "height": 1080,
                 "logicalDpi": 96, "logicalBaseDpi": 96, "dpr": ${CAPTURE_DPR:-2} } ] }
EOF

QT_QPA_PLATFORM="offscreen:configfile=$work/screens.json" \
XDG_CONFIG_HOME="$work/cfg" XDG_RUNTIME_DIR="$work/run" \
HYPRLAND_INSTANCE_SIGNATURE=capture-none \
QML_IMPORT_PATH="$work/qml" LERP_SETTINGS_READ_ONLY=1 \
LERP_SETTINGS_CAPTURE="$out" LERP_SETTINGS_CAPTURE_ROUTES="$routes" \
LERP_SETTINGS_CAPTURE_SCALE="${CAPTURE_DPR:-2}" \
LERP_SETTINGS_CAPTURE_SETTLE="${CAPTURE_SETTLE:-900}" \
    qs -p "$here" 2>&1 | grep -E '\[capture\]|ERROR|TypeError|ReferenceError|is not a type|not installed' || true
ls "$out"
