import QtQuick

QtObject {
    id: waiter

    property var process: null
    property bool hasData: false
    property int interval: 5000
    property bool failOnEmptyExit: false
    property bool pending: false
    property bool failed: false

    function start() {
        pending = true;
        failed = false;
        timer.restart();
    }

    function clear() {
        pending = false;
        failed = false;
        timer.stop();
    }

    onHasDataChanged: if (hasData) clear()

    property Timer timer: Timer {
        interval: waiter.interval
        onTriggered: {
            if (!waiter.pending) return;
            waiter.pending = false;
            waiter.failed = !waiter.hasData;
        }
    }

    property Connections procWatch: Connections {
        target: waiter.process
        function onExited(code) {
            waiter.pending = false;
            waiter.timer.stop();
            waiter.failed = (waiter.failOnEmptyExit || code !== 0) && !waiter.hasData;
        }
    }
}
