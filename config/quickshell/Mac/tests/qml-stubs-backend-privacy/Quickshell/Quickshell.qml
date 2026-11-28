pragma Singleton
// Minimal Quickshell singleton for the privacy-service smoke. execDetached
// records argv instead of spawning the recorder cleanup shell.
import QtQml

QtObject {
    id: shell
    property var vars: ({})
    property var screens: []
    property var calls: []

    function env(name) {
        var value = vars ? vars[name] : undefined;
        return value === undefined || value === null ? "" : String(value);
    }
    function execDetached(program) {
        var next = calls.slice();
        next.push(Array.prototype.slice.call(program));
        calls = next;
    }
    function reset() { calls = []; }
}
