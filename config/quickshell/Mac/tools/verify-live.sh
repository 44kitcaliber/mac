#!/bin/sh
# Live, read-only checks against an already-running Lerp session.
# Never starts a second shell; exits 1 if Lerp is not running.
set -u
cd "$(dirname "$0")/.." || exit 2

usage() {
    cat <<'EOF'
Usage: tools/verify-live.sh [--gallery]

Read-only checks against an already-running `qs -c Lerp`:

  - the shell answers IPC;
  - `plugins list` is a JSON array and `plugins placements` responds;
  - `dock pins` has no duplicate ids;
  - every Settings pane opens (and Settings closes again);
  - new Lerp log lines are reported after a byte-offset marker.

Options:
  --gallery   also enable lerp.gallery if needed, run
              `tools/gallery.sh --check`, then restore the disabled state
  -h, --help  show this help

Exit status is nonzero when the shell is not running, a Settings pane fails,
`dock pins` contains duplicate ids, or the optional gallery check fails.
A log line is reported, not treated as a failure on its own.

Set LERP_LOG to override the discovered qs log file.
EOF
}

GALLERY=0
for arg in "$@"; do
    case "$arg" in
        --gallery) GALLERY=1 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "verify-live: unknown option: $arg (try --help)" >&2; exit 2 ;;
    esac
done

TMP=$(mktemp -d "${TMPDIR:-/tmp}/lerp-verify.XXXXXX") || exit 2

failures=0
settings_open=0
gallery_touched=0
gallery_ran=0
log_file=""
marker=0

qs_cfg=${QS_CONFIG:-Lerp}
ipc() { qs -c "$qs_cfg" ipc call "$@"; }
indent() { sed 's/^/      /' "$@"; }
gallery_is_enabled() { jq -e 'any(.[]; .id == "lerp.gallery" and .enabled == true)' >/dev/null 2>&1; }

cleanup() {
    [ "$gallery_ran" -eq 1 ] && ipc plugins closepanel lerp.gallery >/dev/null 2>&1 || true
    [ "$gallery_touched" -eq 1 ] && ipc plugins disable lerp.gallery >/dev/null 2>&1 || true
    [ "$settings_open" -eq 1 ] && ipc settings toggle >/dev/null 2>&1 || true
    rm -rf "$TMP"
}
trap 'exit 1' 1 2 3 15
trap cleanup 0

pass() { printf 'PASS  %s\n' "$*"; }
fail() { printf 'FAIL  %s\n' "$*"; failures=$((failures + 1)); }
skip() { printf 'SKIP  %s\n' "$*"; }
warn() { printf 'WARN  %s\n' "$*"; }

finish() {
    echo
    if [ "$failures" -eq 0 ]; then
        printf 'PASS  live Lerp checks\n'
        exit 0
    fi
    printf 'FAIL  %s check(s) failed\n' "$failures"
    exit 1
}

if ! command -v qs >/dev/null 2>&1; then
    fail "shell: qs is not installed or not on PATH"
    finish
fi

if ! plugins_json=$(ipc plugins list 2>"$TMP/plugins.err") && [ -z "${QS_CONFIG:-}" ] && [ "$qs_cfg" = "Lerp" ]; then
    qs_cfg=Mac
    plugins_json=$(ipc plugins list 2>"$TMP/plugins.err") || plugins_json=""
fi
if [ -n "$plugins_json" ]; then
    pass "shell: $qs_cfg IPC is responding"
else
    fail "shell: Lerp / Mac is not running"
    [ -s "$TMP/plugins.err" ] && indent "$TMP/plugins.err"
    finish
fi

# Record current log size so only lines written during this run are checked.
state_home="${XDG_STATE_HOME:-$HOME/.local/state}"
if [ -n "${LERP_LOG:-}" ] && [ -f "$LERP_LOG" ]; then
    log_file=$LERP_LOG
elif [ -f "$state_home/lerp/Lerp.log" ]; then
    log_file="$state_home/lerp/Lerp.log"
else
    for log_name in log.qslog log.qslog.log; do
        # shellcheck disable=SC2012,SC2312 # qs uses fixed log basenames; head is fine
        candidate=$(ls -t "$state_home"/quickshell/by-shell/*/"$log_name" 2>/dev/null | head -n 1)
        if [ -n "$candidate" ]; then
            log_file=$candidate
            break
        fi
    done
fi
if [ -n "$log_file" ] && [ -f "$log_file" ]; then
    marker=$(wc -c < "$log_file" 2>/dev/null | tr -d ' ')
    marker=${marker:-0}
    pass "log: marker at byte $marker (${log_file})"
else
    log_file=""
    skip "log: qs log not found (set LERP_LOG to check one)"
fi

printf '%s' "$plugins_json" > "$TMP/plugins.json"
if jq -e 'type == "array"' "$TMP/plugins.json" >/dev/null 2>&1; then
    pass "plugins list: JSON array"
else
    fail "plugins list: response is not a JSON array"
fi

if ipc plugins placements >/dev/null 2>&1; then
    pass "plugins placements: responded"
else
    fail "plugins placements: IPC failed"
fi

if pins_json=$(ipc dock pins 2>/dev/null); then
    if pin_report=$(printf '%s' "$pins_json" | jq -r '
        if type != "array" then
            "response is not a JSON array" | halt_error(3)
        else
            [ .[] | (tostring | ascii_downcase)
                   | if endswith(".desktop") then .[:-8] else . end ] as $names
            | ([$names | group_by(.)[] | select(length > 1) | .[0]]) as $duplicates
            | if ($duplicates | length) > 0 then
                  "duplicate ids: " + ($duplicates | join(", ")) | halt_error(2)
              else
                  "\($names | length) pins, no duplicates"
              end
        end' 2>&1); then
        pass "dock pins: $pin_report"
    else
        fail "dock pins: $pin_report"
    fi
else
    fail "dock pins: IPC failed"
fi

# Route ids only: sectionOrder also has ids, and a section is not a route.
pane_ids=$(sed -n '/^var routes = \[/,$p' ../LerpSettings/settings/SettingsRegistry.js \
    | sed -n 's/.*id: "\([a-z][a-z0-9-]*\)".*/\1/p' | sort -u)
# shellcheck disable=SC2086
set -- $pane_ids
pane_total=$#

if [ "$pane_total" -eq 0 ]; then
    fail "settings: could not read the pane list"
elif ipc settings open >/dev/null 2>"$TMP/settings.err"; then
    settings_open=1
    pass "settings: opened"
    pane_ok=0
    for pane in "$@"; do
        if ipc settings pane "$pane" >/dev/null 2>>"$TMP/settings.err"; then
            pane_ok=$((pane_ok + 1))
        else
            fail "settings pane: $pane IPC failed"
        fi
    done
    if [ "$pane_ok" -eq "$pane_total" ]; then
        pass "settings panes: $pane_ok/$pane_total opened"
    else
        warn "settings panes: only $pane_ok/$pane_total IPC calls succeeded"
    fi
    if ipc settings toggle >/dev/null 2>>"$TMP/settings.err"; then
        settings_open=0
        pass "settings: closed"
    else
        fail "settings: close failed"
    fi
else
    fail "settings: open failed"
    [ -s "$TMP/settings.err" ] && indent "$TMP/settings.err"
fi

if [ "$GALLERY" -eq 1 ]; then
    gallery_ok=0
    if gallery_is_enabled < "$TMP/plugins.json"; then
        gallery_ok=1
        pass "gallery: already enabled"
    elif ipc plugins enable lerp.gallery >/dev/null 2>&1; then
        gallery_touched=1
        gallery_ok=1
        pass "gallery: enabled for the check (will be disabled again)"
    else
        fail "gallery: could not enable lerp.gallery"
    fi

    if [ "$gallery_ok" -eq 1 ]; then
        gallery_ready=0
        tries=0
        while [ "$tries" -lt 10 ]; do
            if ipc plugins list 2>/dev/null | gallery_is_enabled; then
                gallery_ready=1
                break
            fi
            tries=$((tries + 1))
            sleep 1
        done

        if [ "$gallery_ready" -eq 0 ]; then
            fail "gallery: did not appear as enabled"
        else
            gallery_ran=1
            if tools/gallery.sh --check >"$TMP/gallery.out" 2>&1; then
                pass "gallery: screenshot matches the golden"
            else
                fail "gallery: screenshot differs or capture failed"
                tail -n 15 "$TMP/gallery.out" | indent
            fi
        fi
    fi
fi

if [ -n "$log_file" ]; then
    sleep 1
    tail -c +$((marker + 1)) "$log_file" > "$TMP/recent.log" 2>/dev/null || true

    pane_log=$(grep -F '[settings] pane failed:' "$TMP/recent.log" || true)
    if [ -n "$pane_log" ]; then
        fail "settings pane: the log reports a load failure"
        printf '%s\n' "$pane_log" | head -n 10 | indent
    fi

    grep -Ei 'error|failed|cannot|exception|is not defined|is not a function' "$TMP/recent.log" \
        | grep -Fv '[settings] pane failed:' > "$TMP/log-errors.txt" || true
    if [ -s "$TMP/log-errors.txt" ]; then
        warn "log: errors after marker byte $marker"
        head -n 10 "$TMP/log-errors.txt" | uniq | indent
    else
        pass "log: no errors after marker byte $marker"
    fi
fi

finish
