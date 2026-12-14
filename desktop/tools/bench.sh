#!/bin/sh
# Shell benchmark: PSS, idle CPU, capture fds, wakeups, layers.
set -eu
# shellcheck source=/dev/null
. "$(dirname "$0")/_dev.sh"
lerp_resolve_dev "$0"
[ -n "$LERP_DEV" ] || { echo "bench: lerp-dev not found" >&2; exit 1; }
exec "$LERP_DEV" bench "$@"
