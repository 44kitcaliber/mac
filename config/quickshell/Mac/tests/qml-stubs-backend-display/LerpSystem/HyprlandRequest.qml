pragma Singleton
// Recording Hyprland request client. `calls` keeps the exact socket path and
// command string, so tests assert the generated hl.monitor expression and the
// refresh burst rather than any production helper shape.
import QtQml

QtObject {
    id: request
    property var monitors: []
    property var calls: []
    property string monitorsReply: ""
    property bool throwNext: false

    function request(socketPath, command) {
        var next = calls.slice();
        next.push({ socket: socketPath, command: command });
        calls = next;

        if (throwNext) {
            throwNext = false;
            throw new Error("fake Hyprland request failure");
        }
        if (command === "j/monitors")
            return monitorsReply !== "" ? monitorsReply : JSON.stringify(monitors);
        return "ok";
    }
}
