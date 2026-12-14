# Assertion helpers for hypr-helpers-display.test.sh. Sourced by bash; kept POSIX so
# `sh -n` can parse every fixture.
b4_pass=0
b4_fail=0

b4_ok() {
    b4_pass=$((b4_pass + 1))
}

b4_bad() {
    b4_fail=$((b4_fail + 1))
    printf 'FAIL: %s\n' "$1" >&2
    shift
    [ "$#" -eq 0 ] || printf '  %s\n' "$*" >&2
    if [ -n "${OUT_FILE:-}" ] && [ -f "$OUT_FILE" ]; then
        printf '  stdout: ' >&2
        sed -n '1,4p' "$OUT_FILE" | tr '\n' '|' >&2
        printf '\n' >&2
    fi
    if [ -n "${ERR_FILE:-}" ] && [ -f "$ERR_FILE" ]; then
        printf '  stderr: ' >&2
        sed -n '1,4p' "$ERR_FILE" | tr '\n' '|' >&2
        printf '\n' >&2
    fi
    if [ -n "${CASE:-}" ] && [ -f "$CASE/hyprctl.log" ]; then
        printf '  calls: ' >&2
        sed -n '1,6p' "$CASE/hyprctl.log" | tr '\n' '|' >&2
        printf '\n' >&2
    fi
}

assert_eq() { # name expected actual
    if [ "$2" = "$3" ]; then b4_ok; else b4_bad "$1" "wanted [$2] got [$3]"; fi
}

assert_rc() { # name expected
    if [ "${RC:-x}" = "$2" ]; then b4_ok; else b4_bad "$1 (exit $RC, wanted $2)"; fi
}

assert_rc_nonzero() { # name
    if [ "${RC:-0}" -ne 0 ]; then b4_ok; else b4_bad "$1 (exit 0, wanted nonzero)"; fi
}

assert_stdout_line() { # name exact line without newline
    printf '%s\n' "$2" > "$TMP/want"
    if cmp -s "$TMP/want" "$OUT_FILE"; then b4_ok; else b4_bad "$1" "wanted [$2]"; fi
}

assert_stdout_empty() { # name
    if [ ! -s "$OUT_FILE" ]; then b4_ok; else b4_bad "$1 (stdout not empty)"; fi
}

assert_stdout_file() { # name expected-file
    if cmp -s "$2" "$OUT_FILE"; then b4_ok; else b4_bad "$1"; diff -u "$2" "$OUT_FILE" >&2 || true; fi
}

assert_stderr_line() { # name exact line without newline
    printf '%s\n' "$2" > "$TMP/want"
    if cmp -s "$TMP/want" "$ERR_FILE"; then b4_ok; else b4_bad "$1" "wanted stderr [$2]"; fi
}

assert_stderr_empty() { # name
    if [ ! -s "$ERR_FILE" ]; then b4_ok; else b4_bad "$1 (stderr not empty)"; fi
}

assert_stderr_contains() { # name text
    if grep -Fq -- "$2" "$ERR_FILE"; then b4_ok; else b4_bad "$1 (stderr lacks [$2])"; fi
}

assert_stdout_contains() { # name text
    if grep -Fq -- "$2" "$OUT_FILE"; then b4_ok; else b4_bad "$1 (stdout lacks [$2])"; fi
}

assert_file_exists() { # name path
    if [ -e "$2" ]; then b4_ok; else b4_bad "$1 (missing $2)"; fi
}

assert_file_absent() { # name path
    if [ ! -e "$2" ]; then b4_ok; else b4_bad "$1 (unexpected $2)"; fi
}

assert_file_empty() { # name path
    if [ -f "$2" ] && [ ! -s "$2" ]; then b4_ok; else b4_bad "$1 (not an empty file: $2)"; fi
}

assert_file_eq() { # name path expected-file
    if cmp -s "$2" "$3"; then b4_ok; else b4_bad "$1"; diff -u "$3" "$2" >&2 || true; fi
}

assert_file_line() { # name path exact line without newline
    printf '%s\n' "$3" > "$TMP/want"
    if cmp -s "$TMP/want" "$2"; then b4_ok; else b4_bad "$1" "wanted [$3]"; fi
}

assert_file_contains() { # name path text
    if grep -Fq -- "$3" "$2"; then b4_ok; else b4_bad "$1 (missing [$3] in $2)"; fi
}

assert_file_not_contains() { # name path text
    if grep -Fq -- "$3" "$2"; then b4_bad "$1 (found [$3] in $2)"; else b4_ok; fi
}

assert_file_mode() { # name path mode
    got=$(stat -c '%a' "$2" 2>/dev/null || printf '?')
    if [ "$got" = "$3" ]; then b4_ok; else b4_bad "$1 (mode $got, wanted $3)"; fi
}

assert_call() { # name exact tab-separated argv line
    printf '%s\n' "$2" > "$TMP/want"
    if grep -Fxq -- "$2" "$CASE/hyprctl.log"; then b4_ok; else b4_bad "$1 (no call [$2])"; fi
}

assert_no_call() { # name exact tab-separated argv line
    if grep -Fxq -- "$2" "$CASE/hyprctl.log"; then b4_bad "$1 (found call [$2])"; else b4_ok; fi
}

assert_call_count() { # name prefix expected
    got=$(awk -v p="$2" 'index($0, p) == 1 { n++ } END { print n + 0 }' "$CASE/hyprctl.log")
    if [ "$got" = "$3" ]; then b4_ok; else b4_bad "$1 ($got calls starting [$2], wanted $3)"; fi
}

assert_calls_file() { # name expected-file
    if cmp -s "$2" "$CASE/hyprctl.log"; then b4_ok; else b4_bad "$1 (call log differs)"; diff -u "$2" "$CASE/hyprctl.log" >&2 || true; fi
}

assert_no_eval() { # name
    if grep -q '^eval	' "$CASE/hyprctl.log"; then b4_bad "$1 (eval call found)"; else b4_ok; fi
}

assert_no_user_writes() { # name
    found=$(find "$CASE/home" "$CASE/config" "$CASE/cache" -mindepth 1 -print 2>/dev/null | head -n 5)
    if [ -z "$found" ]; then b4_ok; else b4_bad "$1 (wrote under HOME/config/cache: $found)"; fi
}

assert_tree_empty() { # name directory
    found=$(find "$2" -mindepth 1 -print 2>/dev/null | head -n 5)
    if [ -z "$found" ]; then b4_ok; else b4_bad "$1 (unexpected files: $found)"; fi
}
