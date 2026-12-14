# mac

Swappable macOS-inspired Look for the [Lerp](https://github.com/thelerp/lerp) desktop, implementing [`look.toml`](look.toml) against the `Lerp.*` QML SDK.

Ships the menu bar, Dock, Spotlight, Control Center, Settings UI, isolated lock screen, greeter UI, shaders, and `Look.Surface` primitives. All shared services, `SettingsCore`/`SysHelper`, `Lerp.Greeter` backend, portal, and packaging live in [`thelerp/lerp`](https://github.com/thelerp/lerp).

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/desktop-dark.webp">
  <source media="(prefers-color-scheme: light)" srcset="assets/desktop-light.webp">
  <img alt="mac desktop Look" src="assets/desktop-dark.webp">
</picture>

<p align="center">
  <sub><a href="assets/desktop-dark.webp">Dark</a> · <a href="assets/desktop-light.webp">Light</a></sub>
</p>

## Layout

| Path | Contents |
| --- | --- |
| `look.toml` | Look manifest (`id`, paths, settings pages, `Lerp.Core` / `Look.Surface` contract, optional compositor hook) |
| `desktop/` | Main desktop shell (`Bar`, `Dock`, `Desktop`, `ui/`, shaders, variants, tests) |
| `settings/` | Standalone Settings UI (`qs -c LerpSettings`) |
| `lock/` | Isolated lock screen (`qs -c LerpLock`, watchdog, pre-sleep hook, shaders) |
| `greeter/` | `greetd` greeter UI (pairs with `Lerp.Greeter` in `thelerp/lerp`) |
| `surface/` | `Look.Surface` shared primitives, shaders, single copy of `OpenRunde` fonts, and `SurfaceI18n.js` |
| `compositor/` | Optional Hyprland visual overrides (`hyprland.lua`) |
| `scripts/build-shaders.sh` | Compiles `.frag`/`.vert` shaders via Qt 6 `qsb` |
| `tests/` | Offline test runner (`tests/run.sh`), arch-contract, lock, greeter UI, sync, and shader tests |

## Requirements

- [`thelerp/lerp`](https://github.com/thelerp/lerp) (`Lerp.*` QML SDK, `core/settings-core`, `greeter/`)
- Quickshell (`quicklerp` / `qs`) and Qt 6 (`qt6-base`, `qt6-declarative`, `qt6-shadertools`, `qt6-svg`, `qt6-multimedia`)
- Node.js, `jq`, POSIX `sh` for tests (`shellcheck` optional)

## Build & Test

Run the full offline test suite (uses `../lerp` by default or `LERP_DIR` / `LERP_CORE_DIR`):

```sh
sh tests/run.sh
```

Rebuild Qt 6 `.qsb` shaders:

```sh
sh scripts/build-shaders.sh
```

## Related Repositories

- [`thelerp/lerp`](https://github.com/thelerp/lerp): Desktop engine (`core/`, `greeter/`, `lerp-portal`, `lerp-up`, packaging, docs)
- [`thelerp/hyprlerp`](https://github.com/thelerp/hyprlerp): Hyprland fork with in-tree titlebars, Liquid Glass, and `lerp-blur-v1`
- [`thelerp/quicklerp`](https://github.com/thelerp/quicklerp): Quickshell fork
- [`thelerp/greetlerp`](https://github.com/thelerp/greetlerp): `greetd` fork with opt-in seamless Wayland VT handover

## Credits & License

`GPL-3.0-or-later`, see [`LICENSE`](LICENSE), [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md), and [`LICENSES/`](LICENSES/). Parts of the shell, settings, and lock screen derive from [MacShell](https://github.com/0-ss/MacShell) (MIT, Rickky and contributors); bundled fonts and icons keep their MIT and SIL OFL-1.1 notices.
