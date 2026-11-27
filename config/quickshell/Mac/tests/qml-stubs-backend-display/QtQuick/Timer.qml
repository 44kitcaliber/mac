// Fake QML Timer driven by TestClock. Supports the surface DisplayService
// uses: interval, repeat, running, restart(), start(), stop(), triggered.
import QtQml

QtObject {
    id: timer
    property int interval: 0
    property bool repeat: false
    property bool running: false
    property int elapsed: 0
    property int generation: 0
    signal triggered()

    // Also covers a declaration that starts with running: true instead of
    // calling start()/restart(); the service is free to use either style.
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
        // A handler may restart this timer; keep that new run alive.
        if (generation !== current) return;
        if (!repeat) {
            running = false;
            TestClock.unregister(timer);
        } else {
            elapsed = 0;
        }
    }
}
