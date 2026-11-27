#!/bin/sh
# Offscreen behavioural harness for the Settings navigation units:
#   SettingsRouter.qml, SettingsContext.qml and PluginCli.js.
#
# The production files are copied into a temporary tree; the router and context
# run against recording fake registries/stores/facades and inert page stubs, and
# the CLI helper runs in a bare Node VM. No Settings process, shell IPC,
# compositor, Wayland session or user path is touched.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
settings="$root/../LerpSettings/settings"
tmp=$(mktemp -d /tmp/lerp-settings-nav.XXXXXX)
trap 'rm -rf "$tmp"' EXIT INT TERM

fail() {
    echo "settings-nav: $1" >&2
    exit 1
}

cp -R "$root/tests/qml-stubs-settings-nav/." "$tmp/"
cp "$settings/SettingsRouter.qml" "$tmp/LerpSettings/settings/SettingsRouter.qml"
cp "$settings/SettingsContext.qml" "$tmp/LerpSettings/settings/SettingsContext.qml"
cp "$settings/PageHelpers.js" "$tmp/LerpSettings/settings/PageHelpers.js"
printf '  0.7.2  \n' >"$tmp/LerpSettings/VERSION"

# Three extra context trees for missing/empty/spaced VERSION paths. Each needs
# its own copy of the local BarModel/DockModel/PageHelpers files the context imports.
mkdir -p "$tmp/empty/LerpSettings/settings" "$tmp/missing/LerpSettings/settings" \
         "$tmp/space dir/LerpSettings/settings"
for tree in empty missing "space dir"; do
    cp "$settings/SettingsContext.qml" "$tmp/$tree/LerpSettings/settings/SettingsContext.qml"
    cp "$settings/PageHelpers.js" "$tmp/$tree/LerpSettings/settings/PageHelpers.js"
    cp "$tmp/LerpSettings/settings/BarModel.qml" "$tmp/$tree/LerpSettings/settings/BarModel.qml"
    cp "$tmp/LerpSettings/settings/DockModel.qml" "$tmp/$tree/LerpSettings/settings/DockModel.qml"
done
: >"$tmp/empty/LerpSettings/VERSION"
printf '9.9.9\n' >"$tmp/space dir/LerpSettings/VERSION"

# A deliberately unloadable page for the loader error path. It is generated in
# the temporary tree so the repository's qmlformat syntax gate never sees it.
printf 'import QtQuick\nItem { this is not valid qml\n' \
    >"$tmp/LerpSettings/settings/pages/Broken.qml"

qml=""
for c in qml6 /usr/lib/qt6/bin/qml6 qml /usr/lib/qt6/bin/qml; do
    if command -v "$c" >/dev/null 2>&1; then qml=$c; break; fi
done

if [ -n "$qml" ]; then
    case "$(QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$qml" --version 2>&1 | head -1)" in
        *"6."*) ;;
        *) qml="" ;;
    esac
fi

if [ -z "$qml" ]; then
    echo "settings-nav: no Qt6 QML runtime (QML harness skipped)"
else
    # The prototype-key checks in the context harness run by default; the old
    # HEAD defect is documented there separately.
    run_qml() {
        QT_ASSUME_STDERR_HAS_CONSOLE=1 QML_XHR_ALLOW_FILE_READ=1 \
            QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
            QML_IMPORT_PATH="$tmp" timeout 90 "$qml" -I "$tmp" \
            "$tmp/$1-harness.qml"
    }

    for name in router context; do
        log="$tmp/$name.log"
        if ! run_qml "$name" >"$log" 2>&1; then
            cat "$log"
            fail "$name harness failed to run"
        fi
        if grep -Ev 'pages/Broken\.qml|\[settings-router\] page failed|Expected a qualified name' "$log" \
             | grep -Eq "settings-nav-$name: FAIL|TypeError|ReferenceError|SyntaxError|Syntax error|is not defined|is not a function|Cannot read property|Cannot call method"; then
            cat "$log"
            fail "$name harness reported a failure"
        fi
        sed -n "s/^qml: \(settings-nav-$name:.*\)/  \1/p" "$log"
        grep -q "settings-nav-$name: PASS" "$log" || {
            cat "$log"
            fail "$name harness did not report PASS"
        }
    done
fi

if command -v node >/dev/null 2>&1; then
    node "$root/tests/qml-stubs-settings-nav/plugin-cli.test.js" "$settings/PluginCli.js" \
        || fail "PluginCli harness reported a failure"
else
    echo "settings-nav: node not found (PluginCli harness skipped)"
fi

echo "settings-nav: ok"
