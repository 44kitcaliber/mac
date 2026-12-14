pragma Singleton
// Deterministic clock for the DisplayService behaviour smoke.
//
// QtQuick's Timer is a C++ type with no test seam, so the harness shadows the
// QtQuick module with this small clock and Timer. The service still declares
// real Timer objects; only their ticks are driven by TestClock.advance().
// Timers with interval 0 are delivered by flush(), which also runs callbacks
// registered with defer() (the fake FileView uses that for its first load).
import QtQml

QtObject {
    id: clock
    property real now: 0
    property var timers: []
    property var deferred: []

    function defer(fn) {
        var next = deferred.slice();
        next.push(fn);
        deferred = next;
    }

    function register(timer) {
        if (timers.indexOf(timer) < 0) timers.push(timer);
    }

    function unregister(timer) {
        var i = timers.indexOf(timer);
        if (i >= 0) timers.splice(i, 1);
    }

    function flush() {
        var pending = deferred;
        deferred = [];
        for (var d = 0; d < pending.length; d++) pending[d]();
        var due = timers.slice();
        for (var i = 0; i < due.length; i++) {
            var t = due[i];
            if (t.running && t.interval === 0) t.fire();
        }
    }

    function advance(ms) {
        for (var step = 0; step < ms; step++) {
            now++;
            var running = timers.slice();
            for (var i = 0; i < running.length; i++) {
                var t = running[i];
                if (!t.running) continue;
                t.elapsed++;
                if (t.elapsed >= t.interval) {
                    t.elapsed = 0;
                    t.fire();
                }
            }
        }
    }
}
