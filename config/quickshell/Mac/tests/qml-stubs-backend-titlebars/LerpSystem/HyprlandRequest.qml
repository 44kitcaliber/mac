pragma Singleton
// Recording Hyprland socket client. `replies` is a queue of reply strings; an
// empty queue means "ok". A failed reply makes the service retry the whole
// three-request sequence on its next 5 s tick.
import QtQml

QtObject {
    id: request
    property var calls: []
    property var replies: []
    property bool throwNext: false

    function request(socketPath, command) {
        var next = calls.slice();
        next.push({ socket: socketPath, command: command });
        calls = next;

        if (throwNext) {
            throwNext = false;
            throw new Error("fake Hyprland request failure");
        }
        if (replies.length > 0) return replies.shift();
        return "ok";
    }
    function reset() {
        calls = [];
        replies = [];
        throwNext = false;
    }
}
