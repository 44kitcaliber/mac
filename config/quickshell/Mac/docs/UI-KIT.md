# Lerp UI Kit (`UI`)

Shared visual primitives in `config/quickshell/Mac/ui/`, exposed onto `QML_IMPORT_PATH` as `UI`.

## Component contract

- `ui/` is strictly inert: components never import `../services`, never spawn processes, and never touch disk. State flows in via properties; user intent flows out via signals.
- All colors, typography, radii, and motion durations come from `Theme.qml` (honoring `Theme.reduceMotion`, dark/light polarity, and `PluginTheme` overrides).
- Visual golden reference is committed at `tools/goldens/gallery.png` and checked with `tools/gallery.sh`.

## Primitives & Variants

- **Layout & Navigation**: `Section` (grouped settings card), `Field` (label + control row), `NavRow` (drill-down row with optional trailing badge), `StatusRow`, `ScrollArea`, `Divider`, `Link`, `Tag`.
- **Controls**: `Button` (variants: primary, secondary, ghost, destructive), `GlassSwitch`, `GlassSlider`, `GlassSegmented`, `TextField`, `Dropdown`, `ColorSwatch`, `ImageTile`.
- **Feedback & Accessibility**: `FocusRing` (keyboard focus halo), `Spinner`, `EmptyState`, `LiquidScrollBar`.

## Slots & Measurement

- Field rows measure their default content slot using `childrenRect` so arbitrary control heights align without clipping or manual height overrides.
- `Section`, `NavRow`, and `StatusRow` accept leading icons, body labels, and trailing control/badge slots.

## Backward compatibility

- Public primitive property names and signal signatures are stable across `Mac` and `LerpSettings`; breaking renames are audited by `ui/ui-contract.json` (`tests/ui-contract.test.js`).
- Theme overrides flow through `PluginTheme` and `Theme.qml` tokens rather than duplicating primitives.
