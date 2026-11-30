#!/bin/sh
# recent-files.sh prints <epoch>\t<f|d>\t<path>. A path containing a tab must come back intact.
set -eu
cd "$(dirname "$0")/.."

repo=$(CDPATH='' cd -- "../../.." 2>/dev/null && pwd || true)
core_dir=${LERP_CORE_DIR:-${repo:+$repo/../core}}
script="$core_dir/qml/LerpCore/assets/recent-files.sh"
[ -f "$script" ] || { echo "recent-files: missing $script (set LERP_CORE_DIR)" >&2; exit 1; }

tmp=$(mktemp -d "${TMPDIR:-/tmp}/lerp-recent.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM
mkdir -p "$tmp/Documents"
tab=$(printf '\t')
touch "$tmp/Documents/plain.txt" "$tmp/Documents/a${tab}b.txt"

out=$(HOME="$tmp" XDG_DATA_HOME="$tmp/share" bash "$script" 20)
printf '%s\n' "$out" | grep -qF "f${tab}$tmp/Documents/a${tab}b.txt" \
    || { echo "recent-files: tab in filename was truncated:" >&2; printf '%s\n' "$out" >&2; exit 1; }
printf '%s\n' "$out" | grep -qF "f${tab}$tmp/Documents/plain.txt" \
    || { echo "recent-files: plain file missing" >&2; exit 1; }
[ "$(printf '%s\n' "$out" | grep -cF "plain.txt")" -eq 1 ] || { echo "recent-files: duplicate" >&2; exit 1; }
# A bookmark without a timestamp has no usable age and must be skipped.
mkdir -p "$tmp/share" "$tmp/old"
: >"$tmp/old/untimed.txt"
printf '<bookmark href="file://%s/untimed.txt">\n' "$tmp/old" >"$tmp/share/recently-used.xbel"
out=$(HOME="$tmp" XDG_DATA_HOME="$tmp/share" bash "$script" 20)
if printf '%s\n' "$out" | grep -qF untimed.txt; then
    echo "recent-files: untimed bookmark was listed" >&2; exit 1
fi
echo "recent-files: ok"
