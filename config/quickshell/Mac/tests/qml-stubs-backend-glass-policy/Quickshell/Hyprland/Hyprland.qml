pragma Singleton
// Recording Hyprland facade. dispatch only records the Lua expression; the
// signal lets the policy's configreloaded handler be exercised. No socket is
// opened and no compositor is contacted.
import QtQuick

QtObject {
    readonly property string requestSocketPath: "/tmp/lerp-backend-glass-policy-hyprland.sock"
    property var dispatches: []
    signal rawEvent(var event)

    function dispatch(expression) {
        dispatches = dispatches.concat([String(expression)]);
    }

    function reset() {
        dispatches = [];
    }
}
