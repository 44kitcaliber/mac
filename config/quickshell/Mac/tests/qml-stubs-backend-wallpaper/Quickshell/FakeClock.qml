pragma Singleton
// Deterministic clock for the wallpaper smoke. advance() delivers every timer
// whose due time falls inside the window, in due order; flush() also delivers
// interval-0 timers at the current instant (the service's store-load timers).
import QtQuick

QtObject {
    property real now: 0
    property var timers: []

    function register(timer) {
        if (timers.indexOf(timer) < 0) timers.push(timer);
    }
    function unregister(timer) {
        var i = timers.indexOf(timer);
        if (i >= 0) timers.splice(i, 1);
    }
    function flush() {
        var guard = 0;
        while (guard++ < 100) {
            var due = null;
            for (var i = 0; i < timers.length; i++) {
                var t = timers[i];
                if (t.running && t.interval === 0 && (!due || t.due < due.due)) due = t;
            }
            if (!due) return;
            due.fire();
        }
    }
    function advance(ms) {
        var target = now + Math.max(0, ms);
        var guard = 0;
        while (guard++ < 100000) {
            var next = null;
            for (var i = 0; i < timers.length; i++) {
                var t = timers[i];
                if (!t.running || t.due < 0 || t.due > target) continue;
                if (!next || t.due < next.due) next = t;
            }
            if (!next) break;
            now = next.due;
            next.fire();
        }
        now = target;
    }
}
