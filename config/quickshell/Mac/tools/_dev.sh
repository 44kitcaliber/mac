# Shared lerp-dev and sibling checkout discovery for Mac tools.
# Source from a script in config/quickshell/Mac/tools/.

lerp_resolve_dev() {
    _self=$1
    _auto_build=${2:-0}
    if _resolved=$(readlink -f -- "$_self" 2>/dev/null) && [ -n "$_resolved" ]; then
        _self=$_resolved
    fi
    LERP_TOOLS_DIR=$(CDPATH='' cd -- "$(dirname -- "$_self")" && pwd)
    LERP_REPO_ROOT=$(CDPATH='' cd -- "$LERP_TOOLS_DIR/../../../.." 2>/dev/null && pwd || true)

    _core_dir=${LERP_CORE_DIR:-${LERP_REPO_ROOT:+$LERP_REPO_ROOT/../core}}
    if [ -n "$_core_dir" ] && [ -d "$_core_dir/qml/LerpCore" ]; then
        LERP_CORE_DIR=$(CDPATH='' cd -- "$_core_dir" && pwd)
        export LERP_CORE_DIR
    fi

    _lerp_dir=${LERP_REPO_ROOT:+$LERP_REPO_ROOT/../lerp}
    if [ -n "${LERP_DIR:-}" ] && [ ! -d "$LERP_DIR/plugins/builtin" ] && [ ! -f "$LERP_DIR/shell.qml" ]; then
        _lerp_dir=$LERP_DIR
    fi

    _dev=${LERP_DEV:-}
    if [ -z "$_dev" ]; then
        if _dev=$(command -v lerp-dev 2>/dev/null); then
            :
        elif [ -n "$LERP_REPO_ROOT" ] && [ -x "$LERP_REPO_ROOT/build/tools/lerp-dev" ]; then
            _dev=$LERP_REPO_ROOT/build/tools/lerp-dev
        elif [ -n "$_lerp_dir" ]; then
            if [ "$_auto_build" = "1" ] && [ ! -x "$_lerp_dir/build/tools/lerp-dev" ] \
                && [ -f "$_lerp_dir/tools/build-dev.sh" ] && command -v cmake >/dev/null 2>&1; then
                sh "$_lerp_dir/tools/build-dev.sh" >/dev/null || true
            fi
            if [ -x "$_lerp_dir/build/tools/lerp-dev" ]; then
                _dev=$_lerp_dir/build/tools/lerp-dev
            fi
        fi
    fi

    if [ -n "$_dev" ] && [ -x "$_dev" ]; then
        LERP_DEV=$_dev
        export LERP_DEV
    else
        LERP_DEV=""
    fi
}

lerp_export_shell_env() {
    if [ -z "${LERP_DIR:-}" ] || [ -f "$LERP_DIR/manifest.toml" ]; then
        unset LERP_DIR
        if [ -d "$LERP_TOOLS_DIR/../plugins/builtin" ] || [ -f "$LERP_TOOLS_DIR/../shell.qml" ]; then
            LERP_DIR=$(CDPATH='' cd -- "$LERP_TOOLS_DIR/.." && pwd)
            export LERP_DIR
        fi
    fi
    if [ -z "${LERP_SHELL_DIR:-}" ] && [ -n "$LERP_REPO_ROOT" ] \
        && { [ -d "$LERP_REPO_ROOT/config/quickshell/Mac" ] || [ -d "$LERP_REPO_ROOT/config/quickshell/Lerp" ]; }; then
        export LERP_SHELL_DIR="$LERP_REPO_ROOT"
    fi
}
