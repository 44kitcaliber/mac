pragma Singleton
// Minimal Quickshell singleton for the tone-service smoke. `screens` is a
// property, so assigning it emits the screensChanged signal the service binds.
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
