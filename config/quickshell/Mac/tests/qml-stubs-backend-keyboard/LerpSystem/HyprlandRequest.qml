pragma Singleton
// Recording Hyprland request client. `calls` keeps the exact socket path and
// command string; the smoke chooses each reply and can make a call throw.
import QtQml

QtObject {
    id: request
    property var calls: []
    property string devicesReply: "{\"keyboards\":[]}"
    property bool throwNext: false

    function request(socketPath, command) {
        var next = calls.slice();
        next.push({ socket: socketPath, command: command });
        calls = next;

        if (throwNext) {
            throwNext = false;
            throw new Error("fake Hyprland request failure");
        }
        if (command === "j/devices") return devicesReply;
        return "ok";
    }
}
