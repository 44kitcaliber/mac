// Recording Process double for the B5 settings harness.
//
// It never spawns a process. Starting it (running = true) records the argv in
// `invocations`; finish() scripts trimmed stdout, an exit code and the order of
// stdout-stream-finished / exited / running -> false. The real file only reads
// `command`, `running` and the stdout collector, so those are the whole API.
import QtQml

QtObject {
    id: proc
    property var command: []
    property bool running: false
    property var stdout: null
    property var stderr: null
    property int exitCode: 0
    property int starts: 0
    property int stops: 0
    property var invocations: []
    signal exited(int code, int status)

    function resetLog() {
        invocations = [];
        starts = 0;
        stops = 0;
    }

    onRunningChanged: {
        if (running) {
            var copy = [];
            for (var i = 0; i < command.length; i++) copy.push(command[i]);
            var log = invocations.slice();
            log.push(copy);
            invocations = log;
            starts++;
            B5Procs.note(proc);
        } else {
            stops++;
        }
    }

    Component.onCompleted: B5Procs.register(proc)

    // Default order is streamFinished, running=false, exited(core), which is
    // the order a pipe-backed process normally produces. Pass "exit-first" to
    // drive the opposite (unverified in real Quickshell) order.
    function finish(code, out, order) {
        if (!running) return false;
        if (out !== undefined && stdout !== null) stdout.text = String(out);
        if (arguments.length > 3 && arguments[3] !== undefined && stderr !== null)
            stderr.text = String(arguments[3]);
        if (order === "exit-first") {
            running = false;
            exitCode = code;
            exited(code, 0);
            if (out !== undefined && stdout !== null) stdout.streamFinished();
        } else {
            if (out !== undefined && stdout !== null) stdout.streamFinished();
            running = false;
            exitCode = code;
            exited(code, 0);
        }
        return true;
    }

    // A stop that reports running -> false but never delivers exited. HEAD's
    // onRunningChanged fallback must still release the queue; a writer that
    // only listens for exited stalls here.
    function stopWithoutExit(out) {
        if (!running) return false;
        if (out !== undefined && stdout !== null) {
            stdout.text = String(out);
            stdout.streamFinished();
        }
        running = false;
        return true;
    }

    // A spawn failure that never produced stdout. The facade must turn the
    // nonzero exit into "shell-unavailable" instead of throwing or stalling.
    function spawnFailed() {
        if (!running) return false;
        running = false;
        exitCode = 127;
        exited(127, 0);
        return true;
    }
}
