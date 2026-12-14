// Manual Timer for the title-bar smoke: only FakeClock delivers the 80 ms
// coalescing timer and the 5 s retry timer.
import QtQuick

QtObject {
    id: timer
    property int interval: 0
    property bool running: false
    property bool repeat: false
    property real due: -1
    signal triggered()

    onRunningChanged: {
        if (running) {
            due = FakeClock.now + Math.max(0, interval);
            FakeClock.register(timer);
        } else {
            due = -1;
            FakeClock.unregister(timer);
        }
    }
    onIntervalChanged: if (running) due = FakeClock.now + Math.max(0, interval)

    function start() {
        running = true;
        due = FakeClock.now + Math.max(0, interval);
        FakeClock.register(timer);
    }
    function stop() {
        running = false;
    }
    function restart() {
        running = false;
        start();
    }
    function fire() {
        if (!running) return;
        if (repeat) due = FakeClock.now + Math.max(0, interval);
        else running = false;
        triggered();
    }
}
