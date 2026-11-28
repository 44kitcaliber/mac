// Offscreen Process double for PrivacyService.
//
// `running` is often a binding (recordProc follows recRun), so finish() must
// not assign it: the service's onExited clears recRun and the binding then
// turns the process off, exactly as the real single-flight recorder does.
import QtQml

QtObject {
    id: proc
    property var command: []
    property bool running: false
    property var stdout: StdioCollector { }
    property var stderr: StdioCollector { }
    signal exited(int code, int status)

    onRunningChanged: {
        if (running) FakeIo.note(proc);
    }
    Component.onCompleted: FakeIo.register(proc)

    function finish(code, out, err) {
        if (out !== undefined) stdout.text = String(out);
        if (err !== undefined) stderr.text = String(err);
        exited(code, 0);
    }
}
