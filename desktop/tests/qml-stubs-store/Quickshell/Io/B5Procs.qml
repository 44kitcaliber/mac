pragma Singleton
// Registry of fake Processes. Every start is logged with the argv, the active
// count and the sequence number so a smoke can assert one-in-flight without
// reading private helper state from the production file.
import QtQuick

QtObject {
    property var processes: []
    property var starts: []

    function register(proc) {
        if (processes.indexOf(proc) >= 0) return;
        var next = processes.slice();
        next.push(proc);
        processes = next;
    }
    function note(proc) {
        register(proc);
        var active = 0;
        for (var i = 0; i < processes.length; i++)
            if (processes[i].running) active++;
        var copy = [];
        for (var j = 0; j < proc.command.length; j++) copy.push(proc.command[j]);
        var next = starts.slice();
        next.push({ process: proc, command: copy, active: active });
        starts = next;
    }
    function reset() { starts = []; }
    function all() { return processes.slice(); }
    function running() {
        var list = [];
        for (var i = 0; i < processes.length; i++)
            if (processes[i].running) list.push(processes[i]);
        return list;
    }
}
