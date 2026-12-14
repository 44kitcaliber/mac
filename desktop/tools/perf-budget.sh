#!/bin/sh
# Fail when the shell's idle footprint regresses beyond the budget.
#   PERF_PSS_MB=490 PERF_CPU_PCT=0.8 PERF_DMABUF_MAX=8 PERF_WAKEUPS_MAX=20 tools/perf-budget.sh
# Wakeups are opt-in because a 5 s sample is noisy outside a quiet run.
set -eu
budget() {
    awk -v name="$1" -v raw="$2" 'BEGIN {
        bad = (raw !~ /^\+?([0-9]+(\.[0-9]*)?|\.[0-9]+)([eE][+-]?[0-9]+)?$/)
        value = raw + 0
        if (bad || value < 0 || value > 1.7976931348623157e308) {
            print name " must be a finite nonnegative number" > "/dev/stderr"
            exit 1
        }
        printf "%.15g\n", value
    }'
}
BUDGET_PSS=$(budget PERF_PSS_MB "${PERF_PSS_MB:-470}")
BUDGET_CPU=$(budget PERF_CPU_PCT "${PERF_CPU_PCT:-0.8}")
BUDGET_DMABUF=$(budget PERF_DMABUF_MAX "${PERF_DMABUF_MAX:-16}")
BUDGET_WAKEUPS="${PERF_WAKEUPS_MAX:-}"
if [ -n "$BUDGET_WAKEUPS" ]; then
    BUDGET_WAKEUPS=$(budget PERF_WAKEUPS_MAX "$BUDGET_WAKEUPS")
fi
OUT="$("$(dirname "$0")/bench.sh")"
echo "$OUT"
value() {
    printf '%s' "$OUT" | jq -er --arg key "$1" '
        if $key == "qs_procs" then
            if (.qs_procs | type) == "number" and .qs_procs > 0
               and (.qs_procs | floor) == .qs_procs
            then .qs_procs
            else error("benchmark found no running Lerp shell (qs_procs must be a positive count)")
            end
        else
            .[$key] as $value
            | if ($value | type) == "number" and $value >= 0
              then $value
              else error("benchmark produced no valid number for " + $key)
              end
        end'
}
check_limit() {
    if awk -v v="$1" -v b="$2" 'BEGIN{exit !(v>b)}'; then
        printf '%s %s%s > budget %s%s\n' "$3" "$1" "$4" "$2" "$4" >&2
        fail=1
    fi
}
value qs_procs >/dev/null
PSS=$(value pss_mb)
CPU=$(value cpu_pct)
fail=0
check_limit "$PSS" "$BUDGET_PSS" "PSS" " MB"
check_limit "$CPU" "$BUDGET_CPU" "CPU" "%"
DMABUF=$(value dmabuf_fds)
check_limit "$DMABUF" "$BUDGET_DMABUF" "DMA-BUF fds" ""
if [ -n "$BUDGET_WAKEUPS" ]; then
    WAKEUPS=$(value wakeups_per_s)
    check_limit "$WAKEUPS" "$BUDGET_WAKEUPS" "wakeups/s" ""
fi
if [ "$fail" -eq 0 ]; then
    echo "within budget (PSS $PSS MB, CPU $CPU%)"
fi
exit "$fail"
