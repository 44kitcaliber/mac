// Manual Timer shadowing QtQuick.Timer for the offscreen network smokes.
// Same public surface the services use: interval, running, repeat, start(),
// stop(), restart() and triggered.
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
