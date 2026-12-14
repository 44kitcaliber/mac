# Plugin Trust Model

Applies to plugin API v1 (`schemaVersion: 1`, `apiVersion: 1`). See [`PLUGINS.md`](PLUGINS.md) for the manifest, host slots, and `ctx` API.

## Summary

Lerp plugins are QML/JS loaded into the **same Quickshell process** as the shell. They run with your Unix user, environment, and Qt/Quickshell APIs. **There is no sandbox.**

Capabilities are review and hygiene aids, not an isolation boundary:

- `manifest.json` declares what a plugin intends to use (`bar-widget`, `desktop-widget`, `control-tile`, `search-provider`, `command`, `theme`, `service`).
- `ctx` exposes the supported, capability-scoped API (`settings`, `theme`, `osd`, `system`, `notify`).
- `lerp-dev plugin validate` / `lerp-plugin` reject malformed manifests, symlinks, or entry points escaping the plugin directory.
- Installing or updating a plugin never runs post-install hooks and never invokes `sudo`.

Treat installing a third-party plugin like running a script from the same source.

## Trust Boundaries

- **Built-in plugins (`lerp.*`)**: Ship with `LerpCore` under `$XDG_DATA_HOME/lerp/qml/Lerp/Core/plugins/builtin/` and are trusted. User plugins cannot claim the `lerp.` namespace.
- **User plugins**: Live under `$XDG_CONFIG_HOME/lerp/plugins/<id>/`. A duplicate id resolves deterministically: valid beats invalid, user beats built-in, then sorted directory name.
- **Cloned built-ins**: `lerp-plugin clone` copies a built-in to a user id, disables the built-in, and records `clonedFrom`. A clone only inherits first-party host facades when `clonedFrom` names an installed built-in.
- **Lock isolation**: `LerpLock` runs in its own Quickshell process (`qs -c LerpLock`) and never loads plugins.
- **Review before enabling**: `lerp-plugin install` stages into a temporary directory, validates the tree, and moves it into place. Review `manifest.json` and QML sources before enabling third-party plugins.
