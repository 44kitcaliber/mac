pragma Singleton
// Minimal recording Quickshell singleton for the offscreen backend smokes.
// No shell, no IPC socket, no process: execDetached only records its argv.
import QtQuick

QtObject {
    property var vars: ({})
    property var screens: []
    property var calls: []

    function env(name) {
        var value = vars ? vars[name] : undefined;
        return value === undefined || value === null ? "" : String(value);
    }
    function execDetached(program) {
        calls.push(Array.prototype.slice.call(program));
    }
    function iconPath(icon, check) { return ""; }
    function reset() { calls = []; }
}
