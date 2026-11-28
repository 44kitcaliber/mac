// Offscreen Process double for ToneService: records the command, captures
// stdout/stderr and emits exited when the smoke calls finish(code, out, err).
// A real Process clears `running` before exited; this variant does the same.
// Like Quickshell, stdout/stderr default to null: a service must attach a
// StdioCollector, otherwise the output is discarded and `.text` would throw.
import QtQml

QtObject {
    id: proc
    property var command: []
    property bool running: false
    property var stdout: null
    property var stderr: null
    signal exited(int code, int status)

    onRunningChanged: {
        if (running) FakeIo.note(proc);
    }
    Component.onCompleted: FakeIo.register(proc)

    function finish(code, out, err) {
        if (out !== undefined && stdout !== null) stdout.text = String(out);
        if (err !== undefined && stderr !== null) stderr.text = String(err);
        running = false;
        exited(code, 0);
    }
}
