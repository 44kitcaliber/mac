import QtQuick

QtObject {
    id: confirm

    property int interval: 5000
    property string armedKey: ""
    readonly property bool armed: armedKey !== ""

    function isArmed(key) {
        return armedKey === (key !== undefined && key !== null && key !== "" ? String(key) : "default");
    }

    function check(key) {
        var k = key !== undefined && key !== null && key !== "" ? String(key) : "default";
        if (armedKey !== k) {
            armedKey = k;
            timer.restart();
            return false;
        }
        armedKey = "";
        timer.stop();
        return true;
    }

    function reset() {
        armedKey = "";
        timer.stop();
    }

    property Timer timer: Timer {
        interval: confirm.interval
        onTriggered: confirm.armedKey = ""
    }
}
