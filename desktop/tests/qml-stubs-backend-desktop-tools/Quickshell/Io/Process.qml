// Fake Quickshell Process. Starting it only records argv; the smoke feeds
// stdout with finish(), which emits streamFinished before exited. exitOnly()
// models an exit with no collector output on stdout.
import QtQml

QtObject {
    id: process
    property var command: []
    property bool running: false
    property var stdout: null
    property var stderr: null
    property int exitCode: 0
    property var invocations: []
    property int starts: 0
    property int stops: 0
    signal exited(int code, int status)

    onRunningChanged: {
        if (running) {
            var copy = [];
            for (var i = 0; i < command.length; i++) copy.push(command[i]);
            invocations.push(copy);
            starts++;
        } else {
            stops++;
        }
    }

    Component.onCompleted: ProcessLog.register(process)

    function finish(code, out, err) {
        if (!running) return false;
        if (out !== undefined && stdout !== null) stdout.text = String(out);
        if (err !== undefined && stderr !== null) stderr.text = String(err);
        running = false;
        exitCode = code;
        if (out !== undefined && stdout !== null) stdout.streamFinished();
        exited(code, 0);
        return true;
    }

    function exitOnly(code) {
        if (!running) return false;
        running = false;
        exitCode = code;
        exited(code, 0);
        return true;
    }

    function emitExit(code) {
        exitCode = code;
        exited(code, 0);
    }

    function abort() {
        running = false;
    }
}
