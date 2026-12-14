// Fake Quickshell Process for the wallpaper smoke. Starting it records argv;
// the test then supplies the exit status and the two output streams. Streams
// finish before exited, matching the ordering the service relies on for the
// video helper's frame path.
import QtQuick

QtObject {
    id: process
    property var command: []
    property bool running: false
    property var stdout: null
    property var stderr: null
    property int exitCode: 0
    signal exited(int code, int status)

    onRunningChanged: if (running) ProcessRegistry.note(process)
    Component.onCompleted: ProcessRegistry.register(process)
    Component.onDestruction: ProcessRegistry.unregister(process)

    function finish(code, out, err) {
        if (!running) return;
        var outText = out === undefined ? "" : String(out);
        var errText = err === undefined ? "" : String(err);
        running = false;
        exitCode = code;
        if (stdout) {
            stdout.text = outText;
            stdout.streamFinished();
        }
        if (stderr) {
            stderr.text = errText;
            stderr.streamFinished();
        }
        exited(code, 0);
    }
}
