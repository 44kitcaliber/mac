#!/bin/sh
# Behavioral checks for lerp-keybinds against its CLI contract.
# Temporary PATH shims only: no live compositor, IPC, qs, or user files.
set -eu
ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
repo=$(CDPATH='' cd -- "$ROOT/../../.." && pwd)
core_dir=${LERP_CORE_DIR:-$repo/../core}
K=$core_dir/bin/lerp-keybinds
T=$(mktemp -d "${TMPDIR:-/tmp}/lerp-keybinds.XXXXXX")
trap 'rm -rf "$T"' 0 1 2 15
O=$T/out; E=$T/err; L=$T/hl; G=$T/fl
P=0; F=0

ok() { P=$((P+1)); printf 'ok %d - %s\n' "$P" "$1"; }
no() { F=$((F+1)); printf 'not ok %d - %s\n' "$((P+F))" "$1"; if [ "$#" -gt 1 ] && [ -f "$2" ]; then sed 's/^/    /' "$2" >&2; fi; }
st() { if [ "$S" -eq "$2" ]; then ok "$1"; else no "$1 (status $S, wanted $2)"; fi; }
eq() { if cmp -s "$2" "$3"; then ok "$1"; else no "$1"; fi; }
has() { if grep -Fq -- "$2" "$3"; then ok "$1"; else no "$1 (missing: $2)" "$3"; fi; }
empty() { if [ -s "$2" ]; then no "$1 (not empty)" "$2"; else ok "$1"; fi; }
run() { # PATH LERP_DEV command args...
    rp=$1; rd=$2; shift 2
    if env -i PATH="$rp" HOME="$T/home" LERP_DEV="$rd" LERP_DIR="$T/no-lerp" \
        HL="$L" FL="$G" FS="$T/stdin" FIX="$T/x" "$@" >"$O" 2>"$E"; then S=0; else S=$?; fi
}

mkdir -p "$T/t" "$T/b" "$T/x" "$T/home"
for c in sh bash dirname sed awk grep head cat; do
    s=$(command -v "$c"); ln -s "$s" "$T/t/$c"
done
printf '%s\n' '[{"key":"Q","modmask":64,"description":"Terminal","dispatcher":"HL.Dispatcher(exec_cmd)","arg":"kitty"}]' >"$T/x/binds.json"
cat >"$T/b/hyprctl" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$HL"
case "$1 $2" in
  'binds -j') cat "$FIX/binds.json" ;;
  *) exit 127 ;;
esac
EOF
cat >"$T/b/dev" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$FL"
cat > "$FS"
EOF
chmod +x "$T/b/hyprctl" "$T/b/dev"

# keybinds: help and usage need no hyprctl or formatter.
printf '%s\n' 'lerp-keybinds -- print the live Hyprland keybindings as a table or JSON.' >"$T/exp"
for a in -h --help help; do
    run "$T/t" "" "$K" "$a"; st "keybinds $a exit 0" 0; empty "keybinds $a stderr" "$E"
    head -n 1 "$O" >"$T/got"; eq "keybinds $a first line" "$T/exp" "$T/got"
done
for a in --bogus -x; do
    run "$T/t" "" "$K" "$a"; st "keybinds $a exit 2" 2; empty "keybinds $a stdout" "$O"
    has "keybinds $a usage on stderr" 'usage' "$E"
done

# keybinds: missing dependencies.
run "$T/t" "$T/b/dev" "$K"
st "keybinds missing hyprctl exit 1" 1; empty "keybinds missing hyprctl stdout" "$O"
printf '%s\n' 'lerp-keybinds: hyprctl not found (is this a Hyprland session?)' >"$T/exp"
eq "keybinds missing hyprctl stderr" "$T/exp" "$E"; empty "keybinds missing hyprctl formatter not run" "$G"
: >"$L"
run "$T/b:$T/t" "" "$K"
st "keybinds missing formatter exit 1" 1; empty "keybinds missing formatter stdout" "$O"
printf '%s\n' 'lerp-keybinds: lerp-dev not found (run tools/build-dev.sh)' >"$T/exp"
eq "keybinds missing formatter stderr" "$T/exp" "$E"; empty "keybinds missing formatter hyprctl not run" "$L"

# keybinds: LERP_DEV delegation (table, JSON) and ignored extra arguments.
: >"$L"; : >"$G"; rm -f "$T/stdin"
run "$T/b:$T/t" "$T/b/dev" "$K" print extra
st "keybinds table exit 0" 0; empty "keybinds table stderr" "$E"
printf 'binds -j\n' >"$T/exp"; eq "keybinds table hyprctl argv" "$T/exp" "$L"
printf 'keybinds table\n' >"$T/exp"; eq "keybinds table formatter argv" "$T/exp" "$G"
eq "keybinds table formatter stdin" "$T/x/binds.json" "$T/stdin"
: >"$L"; : >"$G"; rm -f "$T/stdin"
run "$T/b:$T/t" "$T/b/dev" "$K" --json extra
st "keybinds json exit 0" 0
printf 'binds -j\n' >"$T/exp"; eq "keybinds json hyprctl argv" "$T/exp" "$L"
printf 'keybinds json\n' >"$T/exp"; eq "keybinds json formatter argv" "$T/exp" "$G"
eq "keybinds json formatter stdin" "$T/x/binds.json" "$T/stdin"

if [ "$F" -ne 0 ]; then printf '%s\n' "lerp-keybinds: $F failed, $P passed" >&2; exit 1; fi
printf '%s\n' "lerp-keybinds: $P passed"
