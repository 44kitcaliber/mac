// Fake QML Timer driven by TestClock. Supports the surface the desktop place
// store uses: interval, repeat, running, start(), restart(), stop(), triggered.
import QtQml

QtObject {
    id: timer
    property int interval: 0
    property bool repeat: false
    property bool running: false
    property int elapsed: 0
    property int generation: 0
    signal triggered()

    onRunningChanged: {
        if (running) TestClock.register(timer);
        else TestClock.unregister(timer);
    }
    Component.onCompleted: {
        if (running) TestClock.register(timer);
    }

    function start() {
        generation++;
        running = true;
        elapsed = 0;
        TestClock.register(timer);
    }
    function restart() { start(); }
    function stop() {
        running = false;
        TestClock.unregister(timer);
    }
    function fire() {
        var current = generation;
        triggered();
        if (generation !== current) return;
        if (!repeat) {
            running = false;
            TestClock.unregister(timer);
        } else {
            elapsed = 0;
        }
    }
}
