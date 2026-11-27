#!/bin/sh
# Offscreen behaviour test for the settings-store/IPC boundary.
#
# Exercises the real LerpSettings/SettingsFacade.qml and
# settings/PluginSettings.qml against recording Process/FileView doubles, a
# read-only SettingsStore double, fake Paths/Settings, and a fake `qs` on PATH.
# No Wayland session, real Quickshell, settings file or plugin directory is
# touched. Copied sources and every fixture live under /tmp/lerp-* and are
# removed on exit.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d /tmp/lerp-settings-store.XXXXXX)
trap 'rm -rf "$tmp"' EXIT INT TERM

app="$tmp/run/app"
run="$tmp/run"
tests="$run/tests"
stubs="$tmp/stubs"
bin="$tmp/bin"
config="$tmp/config"
qslog="$tmp/qs"
mkdir -p "$app/settings" "$tests" "$bin" "$config/lerp/plugins/example.plugin" "$qslog" \
         "$tmp/home" "$tmp/cache" "$tmp/xdg-config" "$tmp/xdg-data"

# The fake store's configHome is rewritten in the temp stub copy so every path
# assertion uses this run's /tmp directory without production code reading env.
cp -R "$root/tests/qml-stubs-store/." "$stubs/"
sed "s|/tmp/lerp-settings-store/config|$config|" \
    "$stubs/B5Env/B5Env.qml" > "$stubs/B5Env/B5Env.qml.new"
mv "$stubs/B5Env/B5Env.qml.new" "$stubs/B5Env/B5Env.qml"

# Real production files, copied by URL. The real qmldir is copied too so a
# missing singleton registration fails the test.
cp "$root/../LerpSettings/SettingsFacade.qml" "$app/SettingsFacade.qml"
cp "$root/../LerpSettings/qmldir" "$app/qmldir"
cp "$root/../LerpSettings/settings/PluginSettings.qml" "$app/settings/PluginSettings.qml"
cp "$stubs/smoke/facade-smoke.qml" "$stubs/smoke/plugin-smoke.qml" \
   "$stubs/smoke/B5Assert.js" "$tests/"
cp "$stubs/fake-bin/qs" "$bin/qs"
chmod +x "$bin/qs"

# A seeded plugin file proves neither side creates or rewrites it.
seed="$config/lerp/plugins/example.plugin/config.json"
printf '%s\n' '{"stored":1}' > "$seed"
seed_sum=$(cksum "$seed")

qml=""
for c in qml6 /usr/lib/qt6/bin/qml6 qml /usr/lib/qt6/bin/qml; do
    if command -v "$c" >/dev/null 2>&1; then qml=$c; break; fi
done
[ -n "$qml" ] || { echo "settings-store: no Qt Quick runtime (skipped)"; exit 0; }
case "$(QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$qml" --version 2>&1 | head -1)" in
  *"6."*) ;;
  *) echo "settings-store: no Qt6 runtime (skipped)"; exit 0 ;;
esac

# Prove the fake qs records argv and stdin, then clear the log. A non-empty log
# after the QML runs means something tried to start a real qs.
printf 'stdin-payload' | B5_QS_DIR="$qslog" PATH="$bin:$PATH" qs \
    -c Lerp ipc call config flush >/dev/null
if ! grep -qx 'arg=flush' "$qslog/argv.log" \
   || ! grep -qx 'stdin-payload' "$qslog/stdin.log"; then
    echo "settings-store: fake qs did not record argv/stdin" >&2
    exit 1
fi
rm -f "$qslog/argv.log" "$qslog/stdin.log"

export PATH="$bin:$PATH"
export B5_QS_DIR="$qslog"
export LERP_SETTINGS_READ_ONLY=1

run_qml() {
    name=$1
    file=$2
    log=$3
    if QT_ASSUME_STDERR_HAS_CONSOLE=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
         QML_IMPORT_PATH="$stubs" HOME="$tmp/home" XDG_CACHE_HOME="$tmp/cache" \
         XDG_CONFIG_HOME="$tmp/xdg-config" XDG_DATA_HOME="$tmp/xdg-data" \
         timeout 90 "$qml" -I "$stubs" -I "$run" \
         "$file" >"$log" 2>&1; then
        if grep -Eq 'TypeError|ReferenceError|is not defined|Unable to assign|Cannot assign' "$log"; then
            cat "$log"
            echo "settings-store: $name QML errors" >&2
            exit 1
        fi
        count=$(sed -n "s/^qml: $name: \([0-9][0-9]*\) behaviour checks$/\1/p" "$log")
        if [ -z "$count" ]; then
            cat "$log"
            echo "settings-store: $name did not report a check count" >&2
            exit 1
        fi
        if [ "$count" -lt 100 ]; then
            cat "$log"
            echo "settings-store: $name ran only $count checks" >&2
            exit 1
        fi
        sed -n "s/^qml: \($name:.*\)/  \1/p" "$log"
    else
        cat "$log"
        echo "settings-store: $name FAILED" >&2
        exit 1
    fi
}

run_qml settings-facade "$tests/facade-smoke.qml" "$tmp/facade.log"
run_qml settings-plugin "$tests/plugin-smoke.qml" "$tmp/plugin.log"

if [ -s "$qslog/argv.log" ] || [ -s "$qslog/stdin.log" ]; then
    echo "settings-store: a real qs process was started during the QML run" >&2
    cat "$qslog/argv.log" 2>/dev/null || true
    exit 1
fi

now_sum=$(cksum "$seed")
if [ "$seed_sum" != "$now_sum" ]; then
    echo "settings-store: the app or a fake rewrote the seeded plugin file" >&2
    exit 1
fi
files=$(find "$config" -type f | wc -l | tr -d ' ')
if [ "$files" -ne 1 ]; then
    echo "settings-store: the app created files under the config home ($files files)" >&2
    find "$config" -type f >&2
    exit 1
fi

# The app registration is part of the public surface: SettingsFacade must stay
# a singleton in the real LerpSettings qmldir.
if ! grep -qx 'singleton SettingsFacade 1.0 SettingsFacade.qml' \
        "$root/../LerpSettings/qmldir"; then
    echo "settings-store: SettingsFacade is not registered as a singleton" >&2
    exit 1
fi

echo "settings-store: ok"
