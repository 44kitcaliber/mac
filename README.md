# mac

The macOS-inspired desktop shell for Lerp on Hyprland and Quickshell, built on [`core`](https://github.com/thelerp/core).

`mac` ships the Liquid Glass menu bar, Dock, Spotlight, Control Center, standalone Settings app, and isolated lock screen. All shared services, plugin runtime, settings schema, C++ `SettingsCore` modules, and core CLI helpers live in `core`.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/desktop-dark.webp">
  <source media="(prefers-color-scheme: light)" srcset="assets/desktop-light.webp">
  <img alt="mac desktop shell" src="assets/desktop-dark.webp">
</picture>

<p align="center">
  <sub><a href="assets/desktop-dark.webp">Dark</a> · <a href="assets/desktop-light.webp">Light</a></sub>
</p>

## Directory layout

| Path | Contents |
| --- | --- |
| `config/quickshell/Mac/` | Quickshell frontend (`Bar`, `Dock`, `Desktop`, `ui/` module, shaders, variants, tests) |
| `config/quickshell/LerpSettings/` | Standalone Settings application (`qs -c LerpSettings`, single-instance) |
| `config/quickshell/LerpLock/` | Isolated lock screen (`qs -c LerpLock`, launcher, watchdog, pre-sleep hook, prebuilt shaders) |
| `scripts/build-shaders.sh` | Compiles `.frag`/`.vert` shaders with Qt 6 `qsb` |
| `tests/` | One-command test runner (`tests/run.sh`), lock screen tests, shader tests, and fixtures |

## Requirements

- [`core`](https://github.com/thelerp/core) (providing `LerpCore` QML services, schema, plugins, CLI helpers, and `SettingsCore` C++ QML modules)
- Quickshell (`qs`) and Qt 6 (`qt6-base`, `qt6-declarative`, `qt6-shadertools`, `qt6-svg`, `qt6-multimedia`)
- Node.js, `jq`, and POSIX `sh` for the offline test suite (`shellcheck` optional)

## Building and testing

Run the full test suite from the repository root (with `../core` present or `LERP_CORE_DIR` set):

```sh
sh tests/run.sh
```

`sh tests/run.sh` executes:

1. Shell static, syntax, and runtime tests (`config/quickshell/Mac/tools/test.sh`)
2. Settings QML lint (`config/quickshell/Mac/tools/qmllint.sh`)
3. Shader compile and fallback checks (`tests/shaders.test.sh`)
4. Lock screen core, hardening, IPC, watchdog, and sleep-hook tests (`tests/lock-*.test.sh`, `tests/hypridle-hook.test.sh`)
5. Offscreen glass shader visual parity (`tests/liquid-visual.test.sh`)

To rebuild Qt 6 shader binaries (`.qsb`):

```sh
sh scripts/build-shaders.sh
```

## Sibling repositories

`mac` is part of the [Lerp](https://github.com/thelerp) desktop repository set alongside [`core`](https://github.com/thelerp/core), [`lerp`](https://github.com/thelerp/lerp), [`hyprdecor`](https://github.com/thelerp/hyprdecor), and [`hyprlerp`](https://github.com/thelerp/hyprlerp).

Cross-repo checks and `lerp-dev`-backed tools automatically probe sibling checkouts next to this directory (`../core`, `../lerp`, `../hyprdecor`) and honour these environment overrides:

| Variable | Default fallback | Purpose |
| --- | --- | --- |
| `LERP_CORE_DIR` | `../core` | Shared `core` checkout (`qml/LerpCore`, `settings-core`, schema, `bin/`) |
| `LERP_DIR` | `../lerp` | Main `lerp` checkout (Hyprland Lua config, session scripts, `manifest.toml`, docs, and `lerp-dev` build) |
| `HYPRDECOR_DIR` | `../hyprdecor` | Window decoration plugin sources checked for option parity |
| `LERP_DEV` | `PATH` → `$LERP_DIR/build/tools/lerp-dev` | Native `lerp-dev` CLI used by catalog, plugin, and visual checks |

When an optional sibling checkout or `lerp-dev` is absent, standalone checks still run in full and optional cross-repo checks print a `SKIP:` line and exit `0`.

## Credits and license

Licensed under the GNU General Public License v3.0 or later (`GPL-3.0-or-later`); see [`LICENSE`](LICENSE), [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md), and [`LICENSES/`](LICENSES/). Derived shell, settings, and lock components originate from [MacShell](https://github.com/0-ss/MacShell) (MIT, Rickky and contributors); bundled fonts and iconography retain their upstream MIT and SIL OFL-1.1 notices.
