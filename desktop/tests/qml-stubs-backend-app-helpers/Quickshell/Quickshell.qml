pragma Singleton
// Recording Quickshell singleton for the AppHelpers offscreen smoke. No shell,
// no IPC, no icon theme: iconPath is a deterministic table and execDetached
// only records the argv it was given.
import QtQuick

QtObject {
    property var screens: []
    property var calls: []
    property var iconCalls: []
    property var iconMap: ({
        "application-x-executable": "/icons/application-x-executable.svg",
        "firefox": "/icons/firefox.svg",
        "file:///x": "/icons/theme-file-x.svg"
    })

    function env(name) {
        return "";
    }

    function execDetached(argv) {
        calls = calls.concat([Array.prototype.slice.call(argv)]);
    }

    function iconPath(name, check) {
        iconCalls = iconCalls.concat([[String(name), check === true]]);
        var key = String(name);
        return Object.prototype.hasOwnProperty.call(iconMap, key) ? iconMap[key] : "";
    }

    function reset() {
        calls = [];
        iconCalls = [];
    }
}
