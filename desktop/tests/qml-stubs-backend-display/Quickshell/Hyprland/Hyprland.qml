pragma Singleton
// Only the socket path is part of the service's request plumbing.
import QtQml

QtObject {
    readonly property string requestSocketPath: "/tmp/lerp-test-hyprland.sock"
    signal rawEvent(var event)
}
