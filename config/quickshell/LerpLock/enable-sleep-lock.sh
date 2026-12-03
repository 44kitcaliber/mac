#!/usr/bin/env bash
# Ensure Hypridle runs the LerpLock launcher before suspend, then restart Hypridle.
set -eu

cfg=${XDG_CONFIG_HOME:-$HOME/.config}
conf="$cfg/hypr/hypridle.conf"
hook="sh $cfg/quickshell/LerpLock/lock-via-ipc.sh --wait"
mkdir -p "$cfg/hypr"

find_lerp_dev() {
    [ -n "${LERP_DEV:-}" ] && { printf '%s\n' "$LERP_DEV"; return 0; }
    command -v lerp-dev 2>/dev/null && return 0
    repo_root=$(CDPATH='' cd -- "$(dirname -- "$0")" 2>/dev/null && cd ../../.. 2>/dev/null && pwd) || return 1
    lerp_dir="$repo_root/../lerp"
    if [ -n "${LERP_DIR:-}" ] && [ ! -d "$LERP_DIR/plugins/builtin" ] && [ ! -f "$LERP_DIR/shell.qml" ]; then
        lerp_dir="$LERP_DIR"
    fi
    for cand in "$repo_root/build/tools/lerp-dev" "$lerp_dir/build/tools/lerp-dev"; do
        if [ -f "$cand" ] && [ -x "$cand" ]; then
            printf '%s\n' "$cand"
            return 0
        fi
    done
    return 1
}

if ! lerp_dev=$(find_lerp_dev); then
    echo "enable-sleep-lock: lerp-dev not found (run tools/build-dev.sh)" >&2
    exit 1
fi

"$lerp_dev" enable-sleep-lock "$conf" "$hook"

# Listener blocks duplicate the shell's idle handling; warn only, never edit.
if grep -Eq '^[[:space:]]*listener[[:space:]]*\{' "$conf" 2>/dev/null; then
    echo "LerpLock: $conf still has Hypridle listener blocks; the shell's Idle service also handles idle lock/DPMS. Remove old listeners if they double-fire." >&2
fi

if command -v systemctl >/dev/null 2>&1 \
   && (systemctl --user is-active --quiet hypridle.service 2>/dev/null \
       || systemctl --user is-enabled --quiet hypridle.service 2>/dev/null); then
    systemctl --user restart hypridle.service >/dev/null 2>&1 || true
elif command -v hypridle >/dev/null 2>&1; then
    pkill -x hypridle >/dev/null 2>&1 || true
    (hypridle >/dev/null 2>&1 &)
fi
