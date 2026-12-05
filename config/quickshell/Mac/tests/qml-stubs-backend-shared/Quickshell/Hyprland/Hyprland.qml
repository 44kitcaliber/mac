pragma Singleton
// Recording compositor facade. toplevels is a plain writable object so the
// smoke can install fixtures; dispatch and refresh calls are captured.
import QtQml

QtObject {
    readonly property string requestSocketPath: "/tmp/lerp-test-hyprland.sock"
    property var toplevels: ({ values: [] })
    property var dispatches: []
    property int refreshes: 0

    signal rawEvent(var event)

    function dispatch(expression) {
        var next = dispatches.slice();
        next.push(String(expression));
        dispatches = next;
    }

    function refreshToplevels() {
        refreshes++;
    }
}
