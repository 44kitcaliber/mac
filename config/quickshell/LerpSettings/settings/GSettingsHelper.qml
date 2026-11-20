import QtQuick
import Quickshell
import Quickshell.Io
import LerpCore
import "PageHelpers.js" as Helpers

QtObject {
    id: gs

    property bool checked: false
    property bool available: false
    property var values: ({})

    signal statusLoaded(var kv)

    readonly property string script: Paths.asset("a11y-gsettings.sh")

    function refresh() {
        if (!statusProc.running) statusProc.running = true;
    }

    function set(schema, key, value) {
        if (!available) return;
        Quickshell.execDetached(["sh", script, "set", schema, key, String(value)]);
    }

    function run(args) {
        Quickshell.execDetached(["sh", script].concat(args));
    }

    property Process statusProc: Process {
        command: ["sh", gs.script, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                var kv = Helpers.parseKeyValues(text);
                gs.available = kv.gsettings === "1";
                gs.values = kv;
                gs.checked = true;
                gs.statusLoaded(kv);
            }
        }
        onExited: gs.checked = true
    }

    Component.onCompleted: refresh()
}
