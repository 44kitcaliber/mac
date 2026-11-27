#!/bin/sh
# Open lerp.gallery, screenshot it with grim, and optionally compare against a golden.
set -eu
# shellcheck source=/dev/null
. "$(dirname "$0")/_dev.sh"
lerp_resolve_dev "$0"
cd "$(dirname "$0")/.."

usage() {
    cat <<'EOF'
Usage: tools/gallery.sh [options]

Opens lerp.gallery, waits for it to paint, then takes one screenshot with
grim. Enable lerp.gallery via `lerp-plugin enable lerp.gallery` first.

Options:
  --check             compare the shot with the golden (exit 1 on a big diff)
  --update            copy the shot over the golden (use deliberately)
  --out FILE          screenshot path (default: $TMPDIR/lerp-gallery.png)
  --golden FILE       golden path (default: tools/goldens/gallery.png)
  --output NAME       grim output, e.g. DP-1 (default: $GALLERY_OUTPUT or DP-1)
  --wait SECONDS      wait before the screenshot (default: 1.5)
  --tolerance PERCENT allowed differing pixels, 0-100 (default: 0.5)
  -h, --help          show this help

Environment: GALLERY_OUTPUT, GALLERY_OUT, GALLERY_GOLDEN, GALLERY_WAIT,
             GALLERY_TOLERANCE.
EOF
}

die() {
    echo "gallery: $*" >&2
    exit 2
}

OUTPUT="${GALLERY_OUTPUT:-DP-1}"
OUT="${GALLERY_OUT:-${TMPDIR:-/tmp}/lerp-gallery.png}"
GOLDEN="${GALLERY_GOLDEN:-tools/goldens/gallery.png}"
WAIT="${GALLERY_WAIT:-1.5}"
TOLERANCE="${GALLERY_TOLERANCE:-0.5}"
CHECK=0
UPDATE=0

while [ $# -gt 0 ]; do
    case "$1" in
        --check) CHECK=1 ;;
        --update) UPDATE=1 ;;
        --out)
            [ $# -ge 2 ] || die "--out needs a file"
            OUT=$2; shift ;;
        --golden)
            [ $# -ge 2 ] || die "--golden needs a file"
            GOLDEN=$2; shift ;;
        --output)
            [ $# -ge 2 ] || die "--output needs a grim output name"
            OUTPUT=$2; shift ;;
        --wait)
            [ $# -ge 2 ] || die "--wait needs seconds"
            WAIT=$2; shift ;;
        --tolerance)
            [ $# -ge 2 ] || die "--tolerance needs a percentage"
            TOLERANCE=$2; shift ;;
        -h|--help) usage; exit 0 ;;
        *) die "unknown option: $1 (try --help)" ;;
    esac
    shift
done

command -v qs >/dev/null 2>&1 || die "qs is not installed or not on PATH"
command -v grim >/dev/null 2>&1 || die "grim is not installed or not on PATH"
command -v jq >/dev/null 2>&1 || die "jq is required"

DEV=$LERP_DEV
[ -n "$DEV" ] || die "lerp-dev not found (run sh tools/build-dev.sh in lerp)"

QS_CFG=${QS_CONFIG:-}
if [ -z "$QS_CFG" ]; then
    if qs -c Lerp ipc call plugins list >/dev/null 2>&1; then
        QS_CFG=Lerp
    elif qs -c Mac ipc call plugins list >/dev/null 2>&1; then
        QS_CFG=Mac
    else
        QS_CFG=Lerp
    fi
fi

# Disabled plugins have no PluginPanel; fail early instead of capturing an empty desktop.
if ! qs -c "$QS_CFG" ipc call plugins list 2>/dev/null \
    | jq -e 'any(.[]; .id == "lerp.gallery" and .enabled == true)' >/dev/null; then
    cat >&2 <<'EOF'
gallery: the shell did not report lerp.gallery as enabled.
  Enable it once, then retry:
    lerp-plugin enable lerp.gallery
  (or use Settings > Plugins > UI Gallery)
  If the shell is not running, start it with: qs -c Lerp (or qs -c Mac)
EOF
    exit 2
fi

echo "gallery: opening lerp.gallery"
qs -c "$QS_CFG" ipc call plugins openpanel lerp.gallery
sleep "$WAIT"

if command -v hyprctl >/dev/null 2>&1; then
    if [ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
        socket=$(ls -t "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"/hypr/*/.socket.sock 2>/dev/null | head -1 || true)
        if [ -n "$socket" ]; then
            HYPRLAND_INSTANCE_SIGNATURE=$(basename "$(dirname "$socket")")
            export HYPRLAND_INSTANCE_SIGNATURE
        fi
    fi
    # Park the pointer away from the panel so hover states do not pollute the shot.
    hyprctl dispatch "hl.dsp.cursor.move({x=10,y=700})" >/dev/null 2>&1 || true
fi

mkdir -p "$(dirname "$OUT")"
if ! grim -o "$OUTPUT" "$OUT"; then
    die "grim could not capture output '$OUTPUT' (check 'grim -o $OUTPUT')"
fi

# Crop to the gallery window so the golden is independent of wallpaper and bar.
if command -v hyprctl >/dev/null 2>&1; then
    clients=$(hyprctl clients -j 2>/dev/null || true)
    monitors=$(hyprctl monitors -j 2>/dev/null || true)
    geometry=$(printf '%s\n%s\n' "$clients" "$monitors" | jq -r --arg output "$OUTPUT" '
        .[0] as $clients | .[1] as $monitors
        | ($monitors | map(select(.name == $output)) | .[0]
           // (if ($monitors | length) == 1 then $monitors[0] else null end)) as $monitor
        | if $monitor == null then empty
          else
              ([$clients[] | select(.title == "UI Gallery" and .mapped == true)][0]) as $client
              | if $client == null then empty
                else "\($client.at[0]) \($client.at[1]) \($client.size[0]) \($client.size[1]) "
                     + "\($monitor.x) \($monitor.y) \($monitor.scale)"
                end
          end' 2>/dev/null || true)
    if [ -n "$geometry" ]; then
        # Inset 3 logical px to avoid rounded-edge antialiasing against the backdrop.
        set -- $geometry
        "$DEV" image-crop --shot "$OUT" --x "$1" --y "$2" --width "$3" --height "$4" \
            --monitor-x "$5" --monitor-y "$6" --scale "$7" --inset 3 \
            || echo "gallery: warning: could not crop to the gallery window" >&2
    fi
fi
echo "gallery: screenshot saved to $OUT"

if [ "$UPDATE" -eq 1 ]; then
    mkdir -p "$(dirname "$GOLDEN")"
    cp "$OUT" "$GOLDEN"
    echo "gallery: golden updated: $GOLDEN"
fi

if [ "$CHECK" -eq 1 ]; then
    if [ ! -f "$GOLDEN" ]; then
        cat >&2 <<EOF
gallery: no golden screenshot at $GOLDEN
  Generate one on the reference output, scale and theme:
    tools/gallery.sh --update
  or save a shot yourself and copy it there:
    tools/gallery.sh --out $GOLDEN
  Goldens are environment-specific (monitor, fractional scale, theme), so do
  not commit one that was produced on a different setup.
EOF
        exit 1
    fi

    "$DEV" image-compare --golden "$GOLDEN" --shot "$OUT" \
        --tolerance "$TOLERANCE" --pixel-threshold 16 --label gallery
fi
