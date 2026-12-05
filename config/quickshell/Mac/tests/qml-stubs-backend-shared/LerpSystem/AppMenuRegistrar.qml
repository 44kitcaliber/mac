pragma Singleton
// Recording resolver: `reply` is returned for every window and `calls` keeps
// each window passed in; `enabled` records enable(). `calls` is appended in place so a resolving binding
// does not depend on its own log.
import QtQml

QtObject {
    property int revision: 0
    property bool enabled: false
    property var reply: ({})
    readonly property var calls: []

    function enable() {
        enabled = true;
    }
    function resolve(window) {
        calls.push(window);
        return reply;
    }
}
