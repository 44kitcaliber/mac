#!/bin/sh
# The safe-mode recovery tool must be a no-op on a normal session and must not
# touch the compositor when asked to dry-run.
set -eu
cd "$(dirname "$0")/.."

tmp=$(mktemp -d "${TMPDIR:-/tmp}/lerp-recovery-test.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM
mkdir -p "$tmp/bin" "$tmp/runtime/hypr/test"
cat > "$tmp/bin/hyprctl" <<'EOF'
#!/bin/sh
printf '%s\n' called > "$HYPR_CALLS"
exit 1
EOF
cat > "$tmp/bin/pgrep" <<'EOF'
#!/bin/sh
[ "$# $*" = "2 -x Hyprland" ] || exit 1
printf '%s\n' 123
EOF
cat > "$tmp/bin/ps" <<'EOF'
#!/bin/sh
[ "$# $*" = "4 -o args= -p 123" ] || exit 1
printf '%s\n' "$HYPR_ARGS"
EOF
chmod +x "$tmp/bin/"*
export PATH="$tmp/bin:$PATH" XDG_CONFIG_HOME="$tmp/config" XDG_STATE_HOME="$tmp/state"
export XDG_RUNTIME_DIR="$tmp/runtime" HYPRLAND_INSTANCE_SIGNATURE=test HYPR_CALLS="$tmp/calls"
export XDG_BIN_HOME="$tmp/bin" XDG_DATA_HOME="$tmp/data"

out=$(HYPR_ARGS=Hyprland tools/recover-safe-mode.sh --dry-run 2>&1)
printf '%s\n' "$out" | grep -q 'not in --safe-mode'
recovery="$XDG_RUNTIME_DIR/hypr/test/recoverycfg.lua"
printf '%s\n' '-- existing recovery file' > "$recovery"
out=$(HYPR_ARGS='Hyprland --safe-mode' tools/recover-safe-mode.sh --dry-run 2>&1)
printf '%s\n' "$out" | grep -Fq "write $recovery and run: hyprctl reload config-only"
[ "$(cat "$recovery")" = '-- existing recovery file' ]
[ ! -e "$recovery.lerp-backup" ]
[ ! -e "$HYPR_CALLS" ] || { echo "recovery: dry-run called hyprctl" >&2; exit 1; }
echo "recovery: ok"
