# AGENTS.md

**mac** — macOS-inspired Quickshell frontend (`Mac/`), standalone Settings app (`LerpSettings/`), and isolated Lock screen (`LerpLock/`), built on `core`.

## Map & Verify

| Area | Path | Verify |
| --- | --- | --- |
| Shell & UI kit | `config/quickshell/Mac/` (`ui/` is inert) | `cd config/quickshell/Mac && sh tools/test.sh` |
| Settings app | `config/quickshell/LerpSettings/` | `cd config/quickshell/Mac && sh tools/qmllint.sh && sh tests/qml-runtime.test.sh` |
| Lock screen | `config/quickshell/LerpLock/` (separate process) | `sh tests/lock-core.test.sh && sh tests/lock-watchdog.test.sh` |
| Shaders | `*.frag` / `*.frag.qsb` | `sh tests/shaders.test.sh` (recompile with `sh scripts/build-shaders.sh`) |

Full offline gate: `sh tests/run.sh < /dev/null`.

## Anti-Slop Rules

- **No banners or prose walls**: never write `// ── ... ──`, `// ═══`, or narrative file headers.
- **Comment *why*, never *what***: one short line for real Qt/QML binding subtleties, shader math, or compositor quirks. Never restate property/branch names or write history logs.
- **Reuse shared primitives**: use `Paths.asset()` / `Paths.fileUrl()` from `LerpCore`, `PageHelpers.js` / `DisplayHelpers.js` / `PageBase` footers in `LerpSettings`, `BarPopover` / `MenuPopoverBase` / `DesktopSheetBase` in `Mac`, and `CanvasDraw.js` / `GlassKnob` / `SettingRowChrome` / `PopupChrome` in `ui/`.
- **Zero dead code**: strip unused props, imports, shaders, and bindings immediately. Never keep no-op toggles or unreachable branches.
- **No test bloat**: test behavior, not brittle source-regex assertions or removed APIs.
- **Zero warnings**: keep `qmlformat`, `qmllint`, and `sh -n` clean.

## Invariants

1. **Lock isolation**: `LerpLock` stays a separate process; a shell crash must never unlock the session.
2. **One writer for `config.json`**: `SettingsStore` (`core`) owns writes; `LerpSettings` writes via `SettingsFacade`.
3. **Inert `ui/` boundary**: `Mac/ui/` never imports services; use `Theme.*` tokens and `Theme.fast/base/slow` durations (no hardcoded hex/ms literals).
4. **Settings page hygiene**: no raw `MouseArea`, `HoverHandler`, `Popup`, `CheckBox`, `RadioButton`, `QtQuick.Controls`, or `SplitParser` in `LerpSettings/settings/`.
5. **XDG paths & privacy**: use `Paths.*` and `${XDG_*:-...}`; zero personal paths or secrets.
6. **Evidence only**: run `sh tests/run.sh` before reporting done. Commit only when asked.
