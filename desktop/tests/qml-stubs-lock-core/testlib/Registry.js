.pragma library

// Shared by the stubs and the driver: LockScreen and PanelWindow instances,
// the session lock, the IPC handler, and every recorded process call.
var screens = [];
var windows = [];
var session = null;
var ipc = null;
var hyprland = null;
var pam = null;
var calls = [];

function record(kind, argv) {
    var copy = [];
    for (var i = 0; i < argv.length; i++) copy.push(String(argv[i]));
    calls.push({ kind: kind, argv: copy });
    console.log("LOCKTEST " + kind + " " + JSON.stringify(copy));
}

function countCalls(kind, name) {
    var n = 0;
    for (var i = 0; i < calls.length; i++) {
        if (calls[i].kind === kind && (name === undefined || calls[i].argv[3] === name)) n++;
    }
    return n;
}
