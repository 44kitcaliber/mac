pragma Singleton
// Minimal recording Quickshell singleton: screens, env and execDetached.
// No shell, IPC socket or process is started; openPath only appends argv here.
import QtQml

QtObject {
    property var vars: ({ HOME: "/tmp/lerp-desktop-tools-home" })
    property var screens: [{ name: "DP-1" }]
    property var calls: []

    function env(name) {
        var value = vars ? vars[name] : undefined;
        return value === undefined || value === null ? "" : String(value);
    }

    function execDetached(program) {
        var copy = [];
        for (var i = 0; i < program.length; i++) copy.push(program[i]);
        var next = calls.slice();
        next.push(copy);
        calls = next;
    }

    function reset() {
        calls = [];
        vars = ({ HOME: "/tmp/lerp-desktop-tools-home" });
        screens = [{ name: "DP-1" }];
    }
}
