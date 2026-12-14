pragma Singleton
// Manual clock for the offscreen NetworkService/BarFacade smokes. Timer.qml in
// this module shadows QtQuick.Timer, so watchdogs and scan idles only fire when
// a test calls advance(); no wall-clock wait is involved.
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
    function reset() {
        now = 0;
        timers = [];
    }
    function advance(ms) {
        var target = now + Math.max(0, ms);
        var guard = 0;
        while (guard++ < 10000) {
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
