#!/bin/sh
# lock-via-ipc.sh state machine with a fake qs: ready locks, busy does not,
# stopping waits and then locks. No live session or locker process.
set -eu
umask 077
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lerp-lock-ipc.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM
mkdir -p "$tmp/bin" "$tmp/runtime" "$tmp/state"
export XDG_RUNTIME_DIR="$tmp/runtime" XDG_STATE_HOME="$tmp/state"
export PATH="$tmp/bin:$PATH"

state="$tmp/state.txt"
calls="$tmp/calls.txt"
cat >"$tmp/bin/qs" <<'SH'
#!/bin/sh
state="$STATE_FILE"
calls="$CALLS_FILE"
case "$*" in
  *" state"*)
    s=$(cat "$state" 2>/dev/null || true)
    if [ "$s" = "down" ]; then exit 255; fi
    if [ "$s" = "hang" ]; then while :; do sleep 0.2; done; fi
    printf '%s\n' "$s"
    if [ "$s" = "stopping" ]; then printf 'ready\n' >"$state"; fi
    ;;
  *" lock"*)
    printf 'lock\n' >>"$calls"
    printf 'busy\n' >"$state"
    ;;
esac
SH
chmod +x "$tmp/bin/qs"
export STATE_FILE="$state" CALLS_FILE="$calls"

helper="$root/config/quickshell/LerpLock/lock-via-ipc.sh"

printf 'ready\n' >"$state"
sh "$helper"
grep -q '^lock$' "$calls" || { echo "ready state did not request a lock" >&2; exit 1; }

: >"$calls"; printf 'busy\n' >"$state"
sh "$helper"
[ ! -s "$calls" ] || { echo "busy state started a competing lock" >&2; exit 1; }

: >"$calls"; printf 'stopping\n' >"$state"
sh "$helper"
grep -q '^lock$' "$calls" || { echo "stopping did not settle and lock" >&2; exit 1; }

# A live but wedged state probe must not hang the helper: it is bounded, then the
# watchdog takes over. Run a copy beside a stub watchdog so no real locker starts.
mkdir -p "$tmp/helper"
cp "$helper" "$tmp/helper/lock-via-ipc.sh"
cat >"$tmp/helper/lock-watchdog.sh" <<SH
#!/bin/sh
: >"$tmp/watchdog-started"
SH
chmod +x "$tmp/helper/lock-watchdog.sh"
: >"$calls"; printf 'hang\n' >"$state"
started_at=$(date +%s)
LERP_LOCK_IPC_TIMEOUT=1 sh "$tmp/helper/lock-via-ipc.sh" \
    || { echo "wedged state probe was not handled safely" >&2; exit 1; }
elapsed=$(( $(date +%s) - started_at ))
[ "$elapsed" -le 5 ] || { echo "wedged state probe blocked for ${elapsed}s" >&2; exit 1; }
tries=0
while [ ! -f "$tmp/watchdog-started" ] && [ "$tries" -lt 20 ]; do
    sleep 0.1
    tries=$((tries + 1))
done
[ -f "$tmp/watchdog-started" ] || { echo "wedged state probe did not start the watchdog" >&2; exit 1; }

# Cold start (no running locker, qs exits 255) with --wait must wait for the
# watchdog-launched locker to come up instead of aborting on the first poll.
rm -f "$tmp/watchdog-started"
cat >"$tmp/helper/lock-watchdog.sh" <<SH
#!/bin/sh
: >"$tmp/watchdog-started"
sleep 0.3
printf 'busy\n' >"$state"
SH
chmod +x "$tmp/helper/lock-watchdog.sh"
printf 'down\n' >"$state"
sh "$tmp/helper/lock-via-ipc.sh" --wait \
    || { echo "cold-start --wait aborted before watchdog started locker" >&2; exit 1; }
[ -f "$tmp/watchdog-started" ] || { echo "cold-start --wait did not start watchdog" >&2; exit 1; }

echo "lock-ipc: ok"
