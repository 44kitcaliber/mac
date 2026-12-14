// Manual Timer shadowing the service's unqualified Timer for the offscreen
// wallpaper smoke. Timers only fire when the test advances FakeClock, so the
// 400 ms debounce, startup scans and the 60 s dynamic check are deterministic.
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
