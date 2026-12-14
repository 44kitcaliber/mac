// Fake Quickshell Process. Starting it only records argv; a test feeds stdout
// with finish(text), which emits streamFinished on the assigned collector.
import QtQuick

QtObject {
    id: process
    property var command: []
    property bool running: false
    property var stdout: null
    property var stderr: null
    property int exitCode: 0
    property var invocations: []
    signal exited(int code, int status)

    onRunningChanged: {
        if (running) invocations.push(Array.prototype.slice.call(command));
    }
    function finish(text) {
        if (!running) return;
        running = false;
        exitCode = 0;
        if (stdout) {
            stdout.text = text === undefined ? "" : String(text);
            stdout.streamFinished();
        }
        exited(0, 0);
    }
}
