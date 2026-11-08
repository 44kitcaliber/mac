pragma Singleton
// Deterministic clock for the backend behaviour smokes. QtQuick's real Timer
// is a C++ type with no test seam, so the harness shadows QtQuick with this
// Timer implementation and advances time explicitly.
import QtQml

QtObject {
    id: clock
    property real now: 0
    property var timers: []

    function register(timer) {
        if (timers.indexOf(timer) < 0) timers.push(timer);
    }

    function unregister(timer) {
        var i = timers.indexOf(timer);
        if (i >= 0) timers.splice(i, 1);
    }

    function advance(ms) {
        for (var step = 0; step < ms; step++) {
            now++;
            var running = timers.slice();
            for (var i = 0; i < running.length; i++) {
                var timer = running[i];
                if (!timer.running) continue;
                timer.elapsed++;
                if (timer.elapsed >= timer.interval) {
                    timer.elapsed = 0;
                    timer.fire();
                }
            }
        }
    }
}
