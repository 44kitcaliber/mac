pragma Singleton
// Recording Hyprland request client. The service sends the live hyprsunset
// temperature command here; no socket is opened.
import QtQml

QtObject {
    id: request
    property var calls: []

    function request(socketPath, command) {
        var next = calls.slice();
        next.push({ socket: socketPath, command: command });
        calls = next;
        return "ok";
    }

    function reset() { calls = []; }
}
