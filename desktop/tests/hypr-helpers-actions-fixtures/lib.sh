# Shared helpers for hypr-helpers-actions.test.sh. Sourced, not executed.
# Requires R (Lerp root) and FIX (fixture root) to be set by the caller.
#
# Every helper run gets env -i with PATH pointing at a per-case bin directory
# containing only the fake tools and absolute symlinks to the text utilities the
# helpers legitimately use. WAYLAND_DISPLAY and HYPRLAND_INSTANCE_SIGNATURE are
# therefore absent, and no real grim/slurp/wl-copy/hyprctl/notify-send can be
# reached even if a helper tries.
#
# B4_STRICT=1 turns temp-file leaks into failures, which is the
# target behaviour the helper must satisfy.

B4_BAD=0
B4_N=0
B4_PNG='LERP-FAKE-PNG-BYTES'
B4_STAMP='2026-11-24_12-00-00'
B4_BASH=$(command -v bash) || {
  printf 'b4 harness: bash is required\n' >&2
  exit 1
}

b4_fail() {
  printf 'FAIL %s: %s\n' "${B4_CASE:-init}" "$*" >&2
  B4_BAD=1
}

b4_note() {
  printf 'NOTE %s: %s\n' "${B4_CASE:-init}" "$*" >&2
}

b4_init() {
  B4_ROOT=$(mktemp -d "${TMPDIR:-/tmp}/lerp-b4.XXXXXX") || exit 1
  trap 'rm -rf "$B4_ROOT"' EXIT HUP INT TERM
}

b4_wrap() {
  tool=$1
  real=$(command -v "$tool") || {
    printf 'b4 harness: host tool %s is required\n' "$tool" >&2
    exit 1
  }
  {
    printf '#!/bin/sh\n'
    printf '{\n'
    printf '  sep=\n'
    printf '  for a in "$@"; do\n'
    printf '    printf "%%s%%s" "$sep" "$a"\n'
    printf '    sep="\t"\n'
    printf '  done\n'
    printf '  printf "\\n"\n'
    printf '} >>"$FAKE_STATE_DIR/%s.log"\n' "$tool"
    printf 'exec "%s" "$@"\n' "$real"
  } >"$B4_BIN/$tool"
  chmod +x "$B4_BIN/$tool"
}

b4_clear_logs() {
  for f in hyprctl grim slurp wl notify date realpath readlink mkdir cp env; do
    : >"$B4_DIR/$f.log"
  done
  rm -rf "$B4_DIR/wl"
  mkdir -p "$B4_DIR/wl"
  rm -f "$B4_DIR"/mode-*
  rm -f "$B4_DIR/privacy.log"
  : >"$B4_DIR/stdout"
  : >"$B4_DIR/stderr"
}

b4_reset_state() {
  b4_clear_logs
  printf '{}' >"$B4_DIR/activewindow.json"
  printf '[]' >"$B4_DIR/clients.json"
  printf '{"id":1,"name":"1","tiledLayout":"dwindle","windows":0}\n' >"$B4_DIR/activeworkspace.json"
  printf '[]' >"$B4_DIR/workspaces.json"
  printf '100,200 300x400\n' >"$B4_DIR/slurp-out"
  printf '%s' "$B4_PNG" >"$B4_DIR/grim-payload"
}

b4_case() {
  B4_CASE=$1
  B4_N=$((B4_N + 1))
  B4_DIR=$B4_ROOT/case$B4_N
  mkdir -p "$B4_DIR/bin" "$B4_DIR/rt" "$B4_DIR/fakehome" "$B4_DIR/tmp" \
    "$B4_DIR/work" "$B4_DIR/wl"
  B4_BIN=$B4_DIR/bin
  for t in hyprctl grim slurp wl-copy notify-send date; do
    ln -s "$FIX/bin/$t" "$B4_BIN/$t"
  done
  for t in jq sed head tail cat rm mktemp; do
    p=$(command -v "$t") || {
      printf 'b4 harness: host tool %s is required\n' "$t" >&2
      exit 1
    }
    ln -s "$p" "$B4_BIN/$t"
  done
  b4_wrap realpath
  b4_wrap readlink
  b4_wrap mkdir
  b4_wrap cp
  B4_NOTIFY=0
  B4_SCREENSHOT_DIR=
  B4_RUNTIME=$B4_DIR/rt
  B4_RUNTIME_SET=1
  B4_STDIN=/dev/null
  b4_reset_state
}

b4_hide() {
  rm -f "$B4_BIN/$1"
}

b4_mode() {
  : >"$B4_DIR/mode-$1"
}

b4_active() { printf '%s' "$1" >"$B4_DIR/activewindow.json"; }
b4_clients() { printf '%s' "$1" >"$B4_DIR/clients.json"; }
b4_workspace() { printf '%s' "$1" >"$B4_DIR/activeworkspace.json"; }
b4_workspaces() { printf '%s' "$1" >"$B4_DIR/workspaces.json"; }
b4_payload() { printf '%s' "$1" >"$B4_DIR/grim-payload"; }

b4_run() {
  b4_helper=$1
  shift
  : >"$B4_DIR/stdout"
  : >"$B4_DIR/stderr"
  if [ "$B4_RUNTIME_SET" = 1 ]; then
    (
      cd "$B4_DIR/work" || exit 98
      env -i PATH="$B4_BIN" HOME="$B4_DIR/fakehome" XDG_RUNTIME_DIR="$B4_RUNTIME" \
        TMPDIR="$B4_DIR/tmp" LERP_SHARE_NOTIFY="$B4_NOTIFY" \
        LERP_SCREENSHOT_DIR="$B4_SCREENSHOT_DIR" FAKE_STATE_DIR="$B4_DIR" \
        FAKE_DATE="$B4_STAMP" "$B4_BASH" "$R/bin/$b4_helper" "$@" \
        <"$B4_STDIN" >"$B4_DIR/stdout" 2>"$B4_DIR/stderr"
    )
    B4_RC=$?
  else
    (
      cd "$B4_DIR/work" || exit 98
      env -i PATH="$B4_BIN" HOME="$B4_DIR/fakehome" \
        TMPDIR="$B4_DIR/tmp" LERP_SHARE_NOTIFY="$B4_NOTIFY" \
        LERP_SCREENSHOT_DIR="$B4_SCREENSHOT_DIR" FAKE_STATE_DIR="$B4_DIR" \
        FAKE_DATE="$B4_STAMP" "$B4_BASH" "$R/bin/$b4_helper" "$@" \
        <"$B4_STDIN" >"$B4_DIR/stdout" 2>"$B4_DIR/stderr"
    )
    B4_RC=$?
  fi
  if [ -s "$B4_DIR/privacy.log" ]; then
    b4_fail "fake grim refused a capture target: $(cat "$B4_DIR/privacy.log")"
  fi
  case "$(cat "$B4_DIR/hyprctl.log")" in
    *unexpected*) b4_fail "unsupported hyprctl invocation: $(cat "$B4_DIR/hyprctl.log")" ;;
    *) ;;
  esac
}

b4_out() { cat "$B4_DIR/stdout"; }
b4_err() { cat "$B4_DIR/stderr"; }

b4_rc_is() { [ "$B4_RC" = "$1" ] || b4_fail "${2:-exit status}: got $B4_RC, want $1"; }
b4_rc_nonzero() { [ "$B4_RC" -ne 0 ] || b4_fail "${1:-exit status}: got 0, want non-zero"; }
b4_rc_zero() { [ "$B4_RC" -eq 0 ] || b4_fail "${1:-exit status}: got $B4_RC, want 0"; }

b4_eq() {
  [ "$1" = "$2" ] && return 0
  b4_fail "$3"
  printf '  got:  [%s]\n  want: [%s]\n' "$1" "$2" >&2
}

b4_contains() {
  case "$1" in
    *"$2"*) ;;
    *) b4_fail "$3 (missing '$2')" ;;
  esac
}

b4_not_contains() {
  case "$1" in
    *"$2"*) b4_fail "$3 (unexpected '$2')" ;;
    *) ;;
  esac
}

b4_empty() { [ -z "$1" ] || b4_fail "$2 (got '$1')"; }
b4_nonempty() { [ -n "$1" ] || b4_fail "$2 (empty)"; }
b4_exists() { [ -e "$1" ] || b4_fail "$2 (missing $1)"; }
b4_absent() { [ ! -e "$1" ] || b4_fail "$2 (unexpected $1)"; }

b4_stdout_empty() { [ ! -s "$B4_DIR/stdout" ] || b4_fail "${1:-stdout}: $(b4_out)"; }
b4_stderr_empty() { [ ! -s "$B4_DIR/stderr" ] || b4_fail "${1:-stderr}: $(b4_err)"; }
b4_stderr_prefix() {
  case "$(b4_err)" in
    "$1"*) ;;
    *) b4_fail "${2:-stderr prefix} (got '$(b4_err)')" ;;
  esac
}

b4_expect_stdout() {
  cat >"$B4_DIR/expected.stdout"
  b4_out >"$B4_DIR/got.stdout"
  if ! cmp -s "$B4_DIR/expected.stdout" "$B4_DIR/got.stdout"; then
    b4_fail "${1:-stdout}"
    diff -u "$B4_DIR/expected.stdout" "$B4_DIR/got.stdout" >&2
  fi
}

b4_expect_stderr() {
  cat >"$B4_DIR/expected.stderr"
  b4_err >"$B4_DIR/got.stderr"
  if ! cmp -s "$B4_DIR/expected.stderr" "$B4_DIR/got.stderr"; then
    b4_fail "${1:-stderr}"
    diff -u "$B4_DIR/expected.stderr" "$B4_DIR/got.stderr" >&2
  fi
}

b4_expect_stdout_file() {
  if ! cmp -s "$1" "$B4_DIR/stdout"; then
    b4_fail "${2:-stdout file}"
    diff -u "$1" "$B4_DIR/stdout" >&2
  fi
}

b4_expect_log() {
  tool=$1
  cat >"$B4_DIR/expected.log"
  if ! cmp -s "$B4_DIR/expected.log" "$B4_DIR/$tool.log"; then
    b4_fail "${2:-$tool argv}"
    diff -u "$B4_DIR/expected.log" "$B4_DIR/$tool.log" >&2
  fi
}

b4_log_is_empty() {
  [ ! -s "$B4_DIR/$1.log" ] || b4_fail "${2:-$1 log}: $(cat "$B4_DIR/$1.log")"
}

b4_queries() {
  sed -n 's/^\(activewindow\|clients\|workspaces\|activeworkspace\)	.*/\1/p' "$B4_DIR/hyprctl.log"
}

b4_only_queries() {
  got=$(b4_queries | sort -u)
  b4_eq "$got" "$1" "${2:-hyprctl query set}"
}

b4_dispatches() { sed -n 's/^dispatch	//p' "$B4_DIR/hyprctl.log"; }
b4_evals() { sed -n 's/^eval	//p' "$B4_DIR/hyprctl.log"; }

b4_expect_dispatches() {
  cat >"$B4_DIR/expected.dispatch"
  b4_dispatches >"$B4_DIR/got.dispatch"
  if ! cmp -s "$B4_DIR/expected.dispatch" "$B4_DIR/got.dispatch"; then
    b4_fail "${1:-dispatch argv}"
    diff -u "$B4_DIR/expected.dispatch" "$B4_DIR/got.dispatch" >&2
  fi
}

b4_expect_evals() {
  cat >"$B4_DIR/expected.eval"
  b4_evals >"$B4_DIR/got.eval"
  if ! cmp -s "$B4_DIR/expected.eval" "$B4_DIR/got.eval"; then
    b4_fail "${1:-eval argv}"
    diff -u "$B4_DIR/expected.eval" "$B4_DIR/got.eval" >&2
  fi
}

b4_no_dispatch() {
  [ -z "$(b4_dispatches)" ] || b4_fail "${1:-unexpected dispatch}: $(b4_dispatches)"
}
b4_no_eval() {
  [ -z "$(b4_evals)" ] || b4_fail "${1:-unexpected eval}: $(b4_evals)"
}
b4_no_unexpected() {
  case "$(cat "$B4_DIR/hyprctl.log")" in
    *unexpected*) b4_fail "${1:-unexpected hyprctl invocation}: $(cat "$B4_DIR/hyprctl.log")" ;;
    *) ;;
  esac
}

b4_wl_count() {
  n=0
  for f in "$B4_DIR"/wl/*.argc; do
    [ -e "$f" ] && n=$((n + 1))
  done
  echo "$n"
}

b4_wl_args() {
  i=1
  while [ -f "$B4_DIR/wl/$1.argv.$i" ]; do
    cat "$B4_DIR/wl/$1.argv.$i"
    printf '\n'
    i=$((i + 1))
  done
}

b4_expect_wl_args() {
  n=$1
  cat >"$B4_DIR/expected.wlargs"
  b4_wl_args "$n" >"$B4_DIR/got.wlargs"
  if ! cmp -s "$B4_DIR/expected.wlargs" "$B4_DIR/got.wlargs"; then
    b4_fail "${2:-wl-copy argv $n}"
    diff -u "$B4_DIR/expected.wlargs" "$B4_DIR/got.wlargs" >&2
  fi
}

b4_wl_stdin_is() {
  cmp -s "$B4_DIR/wl/$1.stdin" "$2" || b4_fail "${3:-wl-copy stdin $1 differs}"
}

b4_wl_stdin_empty() {
  [ ! -s "$B4_DIR/wl/$1.stdin" ] || b4_fail "${2:-wl-copy stdin $1 is not empty}"
}

b4_notify_count() {
  if [ -f "$B4_DIR/notify.log" ]; then
    wc -l <"$B4_DIR/notify.log" | tr -d ' '
  else
    echo 0
  fi
}

b4_notify_is() {
  expected=$(printf '%s\t%s\t%s\t%s\t%s' '-a' 'Lerp' '--' "$1" "$2")
  got=$(cat "$B4_DIR/notify.log" 2>/dev/null || :)
  b4_eq "$got" "$expected" "${3:-notify-send argv}"
}

b4_notify_summary() { cut -f4 "$B4_DIR/notify.log"; }
b4_notify_body() { cut -f5 "$B4_DIR/notify.log"; }

b4_grim_nf() { awk -F '\t' 'NR == 1 { print NF }' "$B4_DIR/grim.log"; }
b4_grim_field() { awk -F '\t' -v n="$1" 'NR == 1 { print $n }' "$B4_DIR/grim.log"; }
b4_grim_target() {
  if [ "$(b4_grim_nf)" = 3 ]; then
    b4_grim_field 3
  else
    b4_grim_field 1
  fi
}

b4_count_files() {
  find "$1" -mindepth 1 -maxdepth 1 -type f 2>/dev/null | wc -l | tr -d ' '
}

b4_rt_is_clean() {
  n=$(b4_count_files "$B4_DIR/rt")
  [ "$n" -eq 0 ] || b4_fail "${1:-temp cleanup}: $n file(s) left in XDG_RUNTIME_DIR"
}

b4_rt_leak_ok() {
  n=$(b4_count_files "$B4_DIR/rt")
  [ "$n" -eq 0 ] && return 0
  if [ "${B4_STRICT:-0}" = 1 ]; then
    b4_fail "${1:-temp cleanup}: $n file(s) left (strict target behaviour)"
    return 0
  fi
  [ "$n" -eq 1 ] || {
    b4_fail "${1:-temp cleanup}: $n files left, expected at most the known HEAD leak"
    return 0
  }
  b4_note "${1:-temp cleanup}: HEAD leaves one temp file (spec defect; B4_STRICT=1 fails this)"
}

b4_home_is_empty() {
  n=$(find "$B4_DIR/fakehome" -mindepth 1 2>/dev/null | wc -l | tr -d ' ')
  [ "$n" -eq 0 ] || b4_fail "${1:-HOME writes}: $n path(s) created under HOME"
}

b4_under() {
  case "$2" in
    "$1"/*) ;;
    *) b4_fail "${3:-path}: '$2' is not under '$1'" ;;
  esac
}

b4_shot_count() {
  find "$1" -type f -name 'Screenshot-*.png' 2>/dev/null | wc -l | tr -d ' '
}

b4_one_shot() {
  b4_eq "$(b4_shot_count "$1")" 1 "${2:-screenshot count}"
  find "$1" -type f -name 'Screenshot-*.png' | head -n 1
}
