pragma Singleton
// Recording stand-in for the Quickshell base singleton.
import QtQuick
import LerpB5Probe 1.0

QtObject {
    property var vars: ({})

    function env(name) {
        var value = vars ? vars[name] : undefined;
        return value === undefined || value === null ? "" : String(value);
    }

    function execDetached(argv) {
        Probe.call("execDetached", [argv]);
    }
}
