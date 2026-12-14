#!/bin/sh
# What this machine runs and what it costs: paste into a bug report.
set -eu
root=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
echo "== shell =="
if ! git -C "$root" ls-files --error-unmatch tools/doctor.sh >/dev/null 2>&1 ||
   ! git -C "$root" log -1 --format='rev %h %ad' --date=short 2>/dev/null; then
    printf 'version: %s\n' "$(cat "$root/VERSION" 2>/dev/null || echo '?')"
fi
cfg="${XDG_CONFIG_HOME:-$HOME/.config}/lerp/config.json"
echo "profile: $(jq -r '.bar.profile // "full"' "$cfg" 2>/dev/null || echo '?')"
echo "backend: ${QSG_RHI_BACKEND:-vulkan(default)}"
echo "== versions =="
qs --version 2>/dev/null | head -1
hyprctl version 2>/dev/null | head -1
echo "== monitor =="
hyprctl monitors -j 2>/dev/null | jq -r '.[0] | "\(.name) \(.width)x\(.height) scale \(.scale)"' 2>/dev/null || true
echo "== cost =="
"$root/tools/bench.sh"
echo "== layers =="
hyprctl layers -j 2>/dev/null | jq -r '[.[] | .levels[] | .[] | .namespace] | unique | @json' 2>/dev/null || true
