pragma Singleton
// Every fake Process registers itself and every start is logged, so the smoke
// can assert one-in-flight sampling and the exact argv without a real shell.
import QtQml

QtObject {
    id: io
    property var processes: []
    property var starts: []

    function register(proc) {
        if (processes.indexOf(proc) < 0) {
            var next = processes.slice();
            next.push(proc);
            processes = next;
        }
    }
    function note(proc) {
        register(proc);
        var active = 0;
        for (var i = 0; i < processes.length; i++)
            if (processes[i].running) active++;
        var next = starts.slice();
        next.push({ process: proc, command: proc.command.slice(), active: active });
        starts = next;
    }
    function reset() {
        starts = [];
    }
    function lastStarted(fragment) {
        for (var i = starts.length - 1; i >= 0; i--) {
            if (starts[i].command.join(" ").indexOf(fragment) >= 0)
                return starts[i].process;
        }
        return null;
    }
    function lastRunning(fragment) {
        for (var i = starts.length - 1; i >= 0; i--) {
            if (starts[i].command.join(" ").indexOf(fragment) >= 0
                && starts[i].process.running)
                return starts[i].process;
        }
        return null;
    }
    function countStarted(fragment) {
        var n = 0;
        for (var i = 0; i < starts.length; i++)
            if (starts[i].command.join(" ").indexOf(fragment) >= 0) n++;
        return n;
    }
    function activeAt(fragment) {
        for (var i = starts.length - 1; i >= 0; i--)
            if (starts[i].command.join(" ").indexOf(fragment) >= 0)
                return starts[i].active;
        return 0;
    }
}
