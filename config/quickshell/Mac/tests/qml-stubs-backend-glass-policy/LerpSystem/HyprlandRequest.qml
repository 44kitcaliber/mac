pragma Singleton
// Recording Hyprland request client. reply is returned verbatim; throwNext
// makes the next request fail so the policy's detection catch can be tested.
import QtQuick

QtObject {
    property var calls: []
    property string reply: ""
    property bool throwNext: false

    function request(socketPath, command) {
        calls = calls.concat([[socketPath, command]]);
        if (throwNext) {
            throwNext = false;
            throw new Error("fake Hyprland request failure");
        }
        return reply;
    }

    function reset() {
        calls = [];
        reply = "";
        throwNext = false;
    }
}
