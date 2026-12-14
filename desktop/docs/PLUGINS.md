# Lerp Plugin System (API v1)

Lerp plugins are QML/JS modules discovered by `LerpCore` (`Plugins.qml`) and loaded into the shell process. See [`TRUST.md`](TRUST.md) for the security model (plugins are not sandboxed).

## Roots & Discovery

- **Built-ins**: `$XDG_DATA_HOME/lerp/qml/Lerp/Core/plugins/builtin/<id>/` (reserved `lerp.*` namespace).
- **User plugins**: `$XDG_CONFIG_HOME/lerp/plugins/<id>/` (cannot claim `lerp.*`).
- Duplicate IDs resolve deterministically: valid beats invalid, user beats built-in, then sorted folder name.

## Manifest (`manifest.json`)

Required fields: `schemaVersion` (`1`), `apiVersion` (`1`), `id` (`^[a-z0-9]+(\.[a-z0-9-]+)+$`), `name`, `version`, `kinds`, `entryPoints`.

Supported `kinds`:
- `bar-widget` — menu-bar item (`entryPoints.barWidget`, optional `barWidget.placement`: `left` | `center` | `right`)
- `desktop-widget` — floating desktop widget (`entryPoints.desktopWidget`, optional `desktopWidget`: `defaultWidth`, `defaultHeight`, `minWidth`, `minHeight`, `resizable`, `draggable`, `sizes`)
- `control-tile` — Control Center tile (`entryPoints.controlTile`, `tile()`, `toggle()`, `setValue(v)`, optional `controlTile`: `title`, `size`: `1x1` | `2x1` | `2x2`)
- `search-provider` — Spotlight search provider (`entryPoints.searchProvider`, `query(text)`, `activate(id, action)`, optional `searchProvider`: `prefix`, `minChars`, `priority`)
- `command` — Spotlight action provider (`entryPoints.command`, `commands()`, `run(id)`)
- `theme` — shell theme override (`entryPoints.theme`)
- `service` — background singleton (`entryPoints.service`, optional `keepLoaded`)

Optional `capabilities` declare intended host APIs (`settings`, `theme`, `osd`, `system`, `notify`, `ipc`).

## Plugin Context (`ctx`)

Every loaded entry receives a `PluginContext` (`ctx`):
- `ctx.pluginId`, `ctx.pluginDir`, `ctx.capabilities` (a **frozen copy** of declared capabilities)
- `ctx.settings` (`values`, `get(key)`, `set(key, value)`, `reset()`)
- `ctx.theme` (active palette, dark/light, accent, fonts, radii)
- `ctx.osd(kind, value, label)` (triggers shell OSD)
- `ctx.system` (capability-gated system facade)

## CLI & IPC

- Manage plugins via `lerp-plugin` (`list`, `install`, `update`, `remove`, `clone`, `enable`, `disable`, `lint`).
- Update plugin settings via IPC: `qs -c Lerp ipc call plugins set <id> <key> <value>` (coerced against the manifest schema/default type via `Manifest.coerceSetting`). Use `Mac` if running the unpacked shell directly.

## Notifications Reload Persistence (`lerp.notifications`)

- Active notifications are queued in `PendingStore.js` so unread items survive a shell reload.
- Explicitly setting `notificationsEnabled: false` clears the queue rather than replaying stale items.
- Replay fidelity limits: live D-Bus handles cannot survive process exit, so replayed entries lose `dismiss()`, the `closed` signal, and action `invoke()` callbacks, and D-Bus calls that arrive while the replacement does not yet own `org.freedesktop.Notifications` are not captured.
