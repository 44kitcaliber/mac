import QtQuick
import LerpB5Probe 1.0

// Recording shell-bar facade for the context's plugin bridge.
QtObject {
    property var pluginStates: [{ id: "example.one", name: "Example", enabled: true }]
    property var pluginThemes: [{ id: "theme.one", name: "One" }]
    property var pluginRefresh: ({
        restart: function () { Probe.call("bar.pluginRefresh.restart", []); }
    })

    function setPluginEnabled(id, on) {
        Probe.call("bar.setPluginEnabled", [id, on]);
    }
}
