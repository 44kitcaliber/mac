pragma Singleton
// Minimal Quickshell singleton for an offscreen smoke. No shell, no IPC.
// `screens` uses the property-change signal the service listens to.
import QtQml

QtObject {
    property var vars: ({})
    property var screens: []

    function env(name) {
        var value = vars ? vars[name] : undefined;
        return value === undefined || value === null ? "" : String(value);
    }
    function execDetached(program) {}
}
