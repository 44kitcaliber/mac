pragma Singleton
// Minimal recording Quickshell singleton: environment, screens, detached
// execution and icon resolution. No shell, IPC socket or process is started.
import QtQml

QtObject {
    property var vars: ({ HOME: "/tmp/lerp-test-home" })
    property var screens: [{ name: "TEST-1" }]
    property var calls: []
    property var iconMap: ({})
    property var iconCalls: []

    function env(name) {
        var value = vars ? vars[name] : undefined;
        return value === undefined || value === null ? "" : String(value);
    }

    function execDetached(program) {
        var copy = [];
        if (program !== undefined && program !== null) {
            for (var i = 0; i < program.length; i++) copy.push(program[i]);
        }
        var next = calls.slice();
        next.push(copy);
        calls = next;
    }

    function iconPath(name, check) {
        var iconCall = [String(name), check === true];
        var log = iconCalls.slice();
        log.push(iconCall);
        iconCalls = log;
        var key = String(name);
        return Object.prototype.hasOwnProperty.call(iconMap, key) ? String(iconMap[key]) : "";
    }
}
