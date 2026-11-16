pragma Singleton
// The layout module does not talk to Hyprland; the socket path is here so the
// import resolves and a rewritten adapter stays free to expose the same context.
import QtQml

QtObject {
    readonly property string requestSocketPath: "/tmp/lerp-desktop-layout-hyprland.sock"
}
