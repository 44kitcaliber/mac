#!/bin/sh
# Shared helpers for LerpLock launcher and watchdog scripts.

unset LERP_LOCK_DEBUG LERP_LOCK_PREVIEW LERP_LOCK_DAEMON LERP_LOCK_PREVIEW_KB \
    LERP_LOCK_TEST_MORPH LERP_LOCK_CLOCK LERP_LOCK_NP LERP_LOCK_ART

uid=$(id -u)
state_home=${XDG_STATE_HOME:-${HOME:+$HOME/.local/state}}
state_dir=${state_home:+$state_home/lerp}

digits_or_default() {
    case $1 in '' | *[!0-9]*) printf '%s' "$2" ;; *) printf '%s' "$1" ;; esac
}

# Owned real directory: private (*00) by default, or non-world-writable when $2=state.
dir_ok() {
    case $1 in /*) ;; *) return 1 ;; esac
    [ -d "$1" ] && [ ! -L "$1" ] || return 1
    info=$(stat -c '%u %a' "$1" 2>/dev/null) || return 1
    [ "${info% *}" = "$uid" ] || return 1
    case ${2:-private}:${info#* } in
        private:*00) return 0 ;;
        state:*[2367]) return 1 ;;
        state:*) return 0 ;;
    esac
    return 1
}

# Same candidate order as shell.qml: XDG_RUNTIME_DIR, /run/user/<uid>, state home.
resolve_runtime_dir() {
    runtime_dir=
    if dir_ok "${XDG_RUNTIME_DIR:-}"; then runtime_dir=$XDG_RUNTIME_DIR; return 0; fi
    if dir_ok "/run/user/$uid"; then runtime_dir=/run/user/$uid; return 0; fi
    [ -n "$state_home" ] || return 0
    [ -d "$state_home" ] || mkdir -p "$state_home" 2>/dev/null
    dir_ok "$state_home" state || return 0
    [ -d "$state_dir" ] || mkdir "$state_dir" 2>/dev/null
    dir_ok "$state_dir" state || return 0
    [ -d "$state_dir/run" ] || mkdir -m 700 "$state_dir/run" 2>/dev/null
    if dir_ok "$state_dir/run"; then runtime_dir=$state_dir/run; fi
}

# Writes a 0600 file without following symlinks or clobbering non-files.
write_private_file() {
    if [ -L "$1" ] || [ -f "$1" ]; then
        [ "$(stat -c '%u' "$1" 2>/dev/null)" = "$uid" ] && rm -f "$1" || return 1
    elif [ -e "$1" ]; then
        return 1
    fi
    (umask 077; set -C; printf '%s' "$2" >"$1") 2>/dev/null
}
