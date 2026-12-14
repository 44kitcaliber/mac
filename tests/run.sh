#!/bin/sh
# One-command test entry for the mac Look repository.
# Uses LERP_CORE_DIR (default ../lerp/core, fallback ../core) for shared Lerp.Core
# modules, schema, services, and CLI helpers.
set -eu

ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"

lerp_dir=${LERP_DIR:-$ROOT/../lerp}
if [ -n "${LERP_CORE_DIR:-}" ] && [ -d "$LERP_CORE_DIR/qml/Lerp/Core" ]; then
    core_dir=$LERP_CORE_DIR
elif [ -d "$lerp_dir/core/qml/Lerp/Core" ]; then
    core_dir="$lerp_dir/core"
elif [ -d "$ROOT/../core/qml/Lerp/Core" ]; then
    core_dir="$ROOT/../core"
else
    core_dir=""
fi
if [ -n "$core_dir" ]; then
    LERP_CORE_DIR=$(CDPATH='' cd -- "$core_dir" && pwd)
    export LERP_CORE_DIR
fi

if [ -z "${LERP_DEV:-}" ]; then
    if command -v lerp-dev >/dev/null 2>&1; then
        LERP_DEV=$(command -v lerp-dev)
        export LERP_DEV
    elif [ -x "$ROOT/build/tools/lerp-dev" ]; then
        LERP_DEV="$ROOT/build/tools/lerp-dev"
        export LERP_DEV
    elif [ -d "$lerp_dir" ]; then
        if [ ! -x "$lerp_dir/build/tools/lerp-dev" ] \
            && [ -f "$lerp_dir/tools/build-dev.sh" ] \
            && command -v cmake >/dev/null 2>&1; then
            sh "$lerp_dir/tools/build-dev.sh" >/dev/null || true
        fi
        if [ -x "$lerp_dir/build/tools/lerp-dev" ]; then
            LERP_DEV="$lerp_dir/build/tools/lerp-dev"
            export LERP_DEV
        fi
    fi
fi

# Runs Node tests, shellcheck, QML syntax gate, and desktop/tests/*.test.sh.
sh desktop/tools/test.sh < /dev/null

sh desktop/tools/qmllint.sh
sh tests/arch-contract.test.sh
sh tests/sync-check.test.sh
sh tests/shaders.test.sh
sh tests/lock-core.test.sh
sh tests/lock-hardening.test.sh
sh tests/lock-ipc.test.sh
sh tests/lock-watchdog.test.sh
sh tests/hypridle-hook.test.sh
sh tests/dialogs.test.sh
sh tests/greeter-ui.test.sh
sh tests/liquid-visual.test.sh

echo "mac tests: ok"
