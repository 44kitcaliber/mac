pragma Singleton
// Fake Hyprland monitor model for the recorder's output policy.
import QtQml

QtObject {
    property var monitors: ({ values: [] })
    property var focusedMonitor: ({ name: "" })
    readonly property string requestSocketPath: "/tmp/lerp-test-hyprland.sock"
}
