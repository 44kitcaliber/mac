pragma Singleton
// Minimal Quickshell base singleton for the Bluetooth service smoke. The
// service only needs the import; these members keep a re-authored service
// from failing if it reads the usual base values.
import QtQuick

QtObject {
    property var vars: ({})
    property var screens: []
    function env(name) {
        var value = vars ? vars[name] : undefined;
        return value === undefined || value === null ? "" : String(value);
    }
    function execDetached(program) { return; }
}
