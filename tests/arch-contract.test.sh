#!/bin/sh
# Look-side architectural contract: desktop/ never imports Lerp.SettingsBackend,
# and settings/ never performs synchronous bridge reads.
set -eu

ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)

if [ -d "$ROOT/desktop" ]; then
    if grep -rnE '^\s*import\s+(Lerp\.SettingsBackend|LerpSettingsBackend)\b' "$ROOT/desktop/" >/dev/null 2>&1; then
        echo "arch-contract: 24/7 desktop shell must never import Lerp.SettingsBackend" >&2
        exit 1
    fi
fi

if [ -d "$ROOT/settings" ]; then
    sync_reads=$(
        { grep -rnE '\b(NetworkBridge|SystemdBridge|AccountsBridge|SecurityBridge|PowerBridge|PrintersBridge|UDisks2Bridge|A11yBridge|ShortcutsBridge|SystemInfo)\.[A-Za-z0-9_]+\(' \
            "$ROOT/settings/" || true; } \
        | grep -vE '\.(refresh|cancelPending|subscribe|set|add|remove|delete|create|activate|renew|apply|restore|btSet|revoke|cancel|mount|unmount|unlock|lock|eject|powerOff|speak|saveSpeech|detectPaperSize)' || true
    )
    if [ -n "$sync_reads" ]; then
        echo "arch-contract: synchronous bridge read found in settings/:" >&2
        printf '%s\n' "$sync_reads" >&2
        exit 1
    fi
fi

echo "mac arch-contract: ok"
