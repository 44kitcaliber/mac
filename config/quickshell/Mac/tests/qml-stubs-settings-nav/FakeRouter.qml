import QtQuick
import LerpB5Probe 1.0

// Minimal router facade used to pin SettingsContext's delegation and the
// absence of extra router members.
QtObject {
    property string currentId: "alpha"
    property bool pushResult: true
    property bool popResult: true

    function push(id, props) {
        Probe.call("router.push", [id, props]);
        return pushResult;
    }
    function pop() {
        Probe.call("router.pop", []);
        return popResult;
    }
}
