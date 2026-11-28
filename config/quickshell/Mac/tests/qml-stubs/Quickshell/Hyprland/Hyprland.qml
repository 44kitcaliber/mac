pragma Singleton
import QtQuick

QtObject {
    signal rawEvent(var event)
    // One fake window and monitor so ShellState's seed, prune and ipc paths run
    // on real data. lastIpcObject mirrors the hyprctl fields those paths read.
    readonly property var toplevels: ({ values: [{
        address: "abc123",
        wayland: {},
        lastIpcObject: {
            address: "0xabc123", at: [0, 0], size: [800, 600],
            workspace: { id: 1 }, monitor: 0, floating: false,
            fullscreen: 0, mapped: true, hidden: false
        }
    }] })
    readonly property var monitors: ({ values: [{
        name: "TEST-1",
        lastIpcObject: {
            name: "TEST-1", x: 0, y: 0, width: 1920, height: 1080,
            scale: 1, activeWorkspace: { id: 1 }, specialWorkspace: { id: 0 }
        }
    }] })
    function refreshToplevels() {}
    function refreshMonitors() {}
}
