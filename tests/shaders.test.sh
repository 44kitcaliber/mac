#!/bin/sh
# Glass shader smoke: compile liquidglass.frag with qsb, check committed
# fallback exists, and keep the runtime builders locked.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
shell_dir="$root/config/quickshell/Mac"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lerp-shaders.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM

qsb=""
for c in qsb qsb6 qsb-qt6 /usr/lib/qt6/bin/qsb /usr/lib64/qt6/bin/qsb /usr/lib/qt/bin/qsb; do
    if command -v "$c" >/dev/null 2>&1; then qsb=$c; break; fi
done
[ -n "$qsb" ] || { echo "shaders: qsb not installed (skipped compile)"; exit 0; }

for f in liquidglass spotlightmeta; do
    [ -s "$shell_dir/$f.frag" ] || { echo "shaders: missing $f.frag" >&2; exit 1; }
    [ -s "$shell_dir/$f.frag.qsb" ] || { echo "shaders: missing committed $f.frag.qsb" >&2; exit 1; }
    "$qsb" --qt6 -o "$tmp/$f.frag.qsb" "$shell_dir/$f.frag" \
        || { echo "shaders: qsb rejected $f.frag" >&2; exit 1; }
    [ -s "$tmp/$f.frag.qsb" ] || { echo "shaders: qsb produced no $f output" >&2; exit 1; }
done

# The UI module must carry its own dust shader: a relative ../ path breaks
# when UI is installed as a module instead of living in the shell tree.
"$qsb" --qt6 -o "$tmp/dust.frag.qsb" "$shell_dir/dust.frag" \
    || { echo "shaders: qsb rejected dust.frag" >&2; exit 1; }
[ -s "$shell_dir/ui/dust.frag.qsb" ] || { echo "shaders: missing ui/dust.frag.qsb" >&2; exit 1; }
grep -q 'resolvedUrl("dust.frag.qsb")' "$shell_dir/ui/Dissolve.qml" \
    || { echo "shaders: Dissolve does not use the module-local dust shader" >&2; exit 1; }

grep -q 'flock' "$shell_dir/components/BarGlass.qml" \
    || { echo "shaders: bar builder has no flock" >&2; exit 1; }
grep -q '\$1.qsb' "$shell_dir/components/BarGlass.qml" \
    || { echo "shaders: bar builder has no committed-qsb fallback" >&2; exit 1; }

echo "shaders: ok"
