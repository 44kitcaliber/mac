#!/bin/sh
# Offline tests for LerpLock's launcher watchdog: a crash while locked restarts
# a bounded number of times; a clean unlock stops the watchdog and removes the
# sentinel; a locker that is still running but stops answering its IPC is
# terminated and replaced, and a locker that never recovers still hits the
# bounded restart budget.
set -eu
umask 077
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
watchdog="$root/config/quickshell/LerpLock/lock-watchdog.sh"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lock-watchdog.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM
mkdir -p "$tmp/bin"

fail() {
    echo "$*" >&2
    exit 1
}

# ── a crash while locked restarts, then gives up at the budget ────────────
mkdir -p "$tmp/crash-runtime" "$tmp/crash-state"
cat >"$tmp/bin/qs" <<'SH'
#!/bin/sh
sleep 0.05
exit 1
SH
chmod +x "$tmp/bin/qs"

rc=0
XDG_RUNTIME_DIR="$tmp/crash-runtime" XDG_STATE_HOME="$tmp/crash-state" PATH="$tmp/bin:$PATH" \
    timeout 8 sh "$watchdog" || rc=$?
rc=${rc:-0}
[ "$rc" -eq 1 ] || fail "watchdog did not give up after repeated crashes (rc=$rc)"
[ -f "$tmp/crash-runtime/lerp-lock/locked" ] || fail "crash removed the lock sentinel"
grep -q 'giving up after 5 restarts' "$tmp/crash-state/lerp/lock.log" \
    || fail "watchdog log does not explain the restart budget"
[ ! -f "$tmp/crash-runtime/lerp-lock/watchdog.pid" ] || fail "watchdog left its pidfile behind"

# ── a clean unlock stops the watchdog ─────────────────────────────────────
mkdir -p "$tmp/unlock-runtime" "$tmp/unlock-state"
cat >"$tmp/bin/qs" <<'SH'
#!/bin/sh
rm -f "${XDG_RUNTIME_DIR:-/tmp}/lerp-lock/locked"
exit 0
SH
chmod +x "$tmp/bin/qs"

XDG_RUNTIME_DIR="$tmp/unlock-runtime" XDG_STATE_HOME="$tmp/unlock-state" PATH="$tmp/bin:$PATH" \
    timeout 8 sh "$watchdog"
[ ! -f "$tmp/unlock-runtime/lerp-lock/locked" ] || fail "clean unlock left the sentinel"
grep -q 'clean unlock' "$tmp/unlock-state/lerp/lock.log" \
    || fail "watchdog log does not record the clean unlock"

# ── a live but hung locker is replaced after one bounded IPC timeout ──────
# The first launch stays alive and never answers `lockscreen state`; the
# replacement launch unlocks cleanly. The watchdog must notice within the
# configured timeout, log why, and exit through the normal clean-unlock path.
mkdir -p "$tmp/hung-runtime" "$tmp/hung-state"
cat >"$tmp/bin/qs" <<'SH'
#!/bin/sh
case "$*" in
    *"ipc call lockscreen state"*) exec sleep 30 ;;
esac
calls="${XDG_RUNTIME_DIR:-/tmp}/qs.calls"
n=$(cat "$calls" 2>/dev/null || printf '0')
n=$((n + 1))
printf '%s\n' "$n" >"$calls"
if [ "$n" -eq 1 ]; then
    exec sleep 30          # alive, but wedged: no IPC answer
fi
rm -f "${XDG_RUNTIME_DIR:-/tmp}/lerp-lock/locked"
exit 0
SH
chmod +x "$tmp/bin/qs"

rc=0
LERP_LOCK_WATCHDOG_CHECK_INTERVAL=1 LERP_LOCK_WATCHDOG_IPC_TIMEOUT=1 \
XDG_RUNTIME_DIR="$tmp/hung-runtime" XDG_STATE_HOME="$tmp/hung-state" PATH="$tmp/bin:$PATH" \
    timeout 8 sh "$watchdog" || rc=$?
rc=${rc:-0}
[ "$rc" -eq 0 ] || fail "a hung locker was not replaced and unlocked cleanly (rc=$rc)"
grep -q "did not answer within 1s" "$tmp/hung-state/lerp/lock.log" \
    || fail "watchdog log does not explain the IPC timeout"
grep -q 'clean unlock' "$tmp/hung-state/lerp/lock.log" \
    || fail "watchdog did not finish through the clean-unlock path after a hung locker"
[ "$(cat "$tmp/hung-runtime/qs.calls" 2>/dev/null || printf '0')" -eq 2 ] \
    || fail "watchdog did not restart the hung locker exactly once"
[ ! -f "$tmp/hung-runtime/lerp-lock/locked" ] || fail "hung-locker restart left the sentinel"
[ ! -f "$tmp/hung-runtime/lerp-lock/watchdog.pid" ] || fail "watchdog left its pidfile behind after a hung locker"

# ── a locker that never answers still hits the bounded restart budget ─────
mkdir -p "$tmp/wedged-runtime" "$tmp/wedged-state"
cat >"$tmp/bin/qs" <<'SH'
#!/bin/sh
case "$*" in
    *"ipc call lockscreen state"*) exec sleep 30 ;;
esac
exec sleep 30
SH
chmod +x "$tmp/bin/qs"

rc=0
LERP_LOCK_WATCHDOG_CHECK_INTERVAL=0 LERP_LOCK_WATCHDOG_IPC_TIMEOUT=0 \
XDG_RUNTIME_DIR="$tmp/wedged-runtime" XDG_STATE_HOME="$tmp/wedged-state" PATH="$tmp/bin:$PATH" \
    timeout 8 sh "$watchdog" || rc=$?
rc=${rc:-0}
[ "$rc" -eq 1 ] || fail "watchdog did not give up on a permanently wedged locker (rc=$rc)"
grep -q 'did not answer within 0s' "$tmp/wedged-state/lerp/lock.log" \
    || fail "watchdog log does not record the wedged IPC probe"
grep -q 'giving up after 5 restarts' "$tmp/wedged-state/lerp/lock.log" \
    || fail "wedged-locker restarts escaped the bounded budget"
[ -f "$tmp/wedged-runtime/lerp-lock/locked" ] || fail "give-up removed the lock sentinel"
[ ! -f "$tmp/wedged-runtime/lerp-lock/watchdog.pid" ] || fail "watchdog left its pidfile behind when giving up"

# ── SIGTERM stops the watchdog for good and keeps the sentinel ────────────
# A TERM handler that merely cleaned up and returned would let the crash loop
# keep launching lockers. The watchdog must exit 143, launch nothing further and
# leave the lock sentinel in place (the session is still locked).
mkdir -p "$tmp/term-runtime" "$tmp/term-state"
cat >"$tmp/bin/qs" <<'SH'
#!/bin/sh
echo x >>"${XDG_RUNTIME_DIR:-/tmp}/qs.launches"
sleep 0.2
exit 1
SH
chmod +x "$tmp/bin/qs"

XDG_RUNTIME_DIR="$tmp/term-runtime" XDG_STATE_HOME="$tmp/term-state" PATH="$tmp/bin:$PATH" \
    sh "$watchdog" &
wpid=$!
n=0
while [ ! -s "$tmp/term-runtime/qs.launches" ] && [ "$n" -lt 50 ]; do
    sleep 0.1
    n=$((n + 1))
done
kill -TERM "$wpid" 2>/dev/null || true
n=0
while kill -0 "$wpid" 2>/dev/null && [ "$n" -lt 30 ]; do
    sleep 0.1
    n=$((n + 1))
done
if kill -0 "$wpid" 2>/dev/null; then
    kill -9 "$wpid" 2>/dev/null || true
    wait "$wpid" 2>/dev/null || true
    fail "watchdog kept running after SIGTERM"
fi
rc=0
wait "$wpid" || rc=$?
[ "$rc" -eq 143 ] || fail "watchdog did not exit 143 on SIGTERM (rc=$rc)"
launches=$(wc -l <"$tmp/term-runtime/qs.launches")
sleep 1
[ "$(wc -l <"$tmp/term-runtime/qs.launches")" -eq "$launches" ] \
    || fail "watchdog launched LerpLock again after SIGTERM"
[ -f "$tmp/term-runtime/lerp-lock/locked" ] || fail "SIGTERM removed the lock sentinel"
[ ! -f "$tmp/term-runtime/lerp-lock/watchdog.pid" ] || fail "SIGTERM left the pidfile behind"

# ── static contract ───────────────────────────────────────────────────────
# The shipped helper is one-shot: no idle daemon is launched.
grep -q 'qs -c LerpLock' "$watchdog" || fail "watchdog does not launch LerpLock"
grep -q 'ipc call lockscreen state' "$watchdog" || fail "watchdog has no lockscreen IPC liveness probe"
grep -q 'LERP_LOCK_WATCHDOG_IPC_TIMEOUT' "$watchdog" || fail "watchdog has no configurable IPC timeout"
grep -q 'LERP_LOCK_WATCHDOG_CHECK_INTERVAL' "$watchdog" || fail "watchdog has no configurable probe interval"
# Wedged restarts must not reset the budget just because the process had been
# alive past the crash-reset threshold, or a hang loop would never end.
grep -q '\[ "\$terminated" -eq 0 \] && \[ \$((now - started)) -ge 5 \]' "$watchdog" \
    || fail "watchdog lets a wedged locker reset the restart budget"
if grep -Eq 'LERP_LOCK_DAEMON=[01]' "$root/config/quickshell/LerpLock/lock-via-ipc.sh"; then
    fail "lock-via-ipc still launches the optional daemon"
fi
grep -q 'one-shot' "$root/config/quickshell/LerpLock/README.md" \
    || fail "LerpLock README does not describe the one-shot flow"

echo "lock-watchdog: ok"
