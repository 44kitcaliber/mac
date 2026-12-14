pragma Singleton
// Registry of every fake Process instance, plus a global start log. Tests take
// a start-count marker, act, then inspect the exact argv sequence the service
// generated without running a real helper.
import QtQml

QtObject {
    property var all: []
    property var events: []

    function register(process) {
        var next = all.slice();
        next.push(process);
        all = next;
    }
    function unregister(process) {
        var next = [];
        for (var i = 0; i < all.length; i++) if (all[i] !== process) next.push(all[i]);
        all = next;
    }
    function note(process) {
        var next = events.slice();
        next.push({ process: process, command: Array.prototype.slice.call(process.command) });
        events = next;
    }
    function running() {
        var out = [];
        for (var i = 0; i < all.length; i++) if (all[i].running) out.push(all[i]);
        return out;
    }
}
