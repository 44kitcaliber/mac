pragma Singleton
// Recording `j/activewindow` client: `reply` is returned verbatim,
// `throwNext` raises once, and `calls` keeps socket path plus command.
import QtQml

QtObject {
    property string reply: "{}"
    property bool throwNext: false
    property var calls: []

    function request(socketPath, command) {
        var next = calls.slice();
        next.push({ socket: String(socketPath), command: String(command) });
        calls = next;
        if (throwNext) {
            throwNext = false;
            throw new Error("fake Hyprland request failure");
        }
        return reply;
    }
}
