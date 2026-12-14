pragma Singleton
import QtQml

QtObject {
    property var all: []

    function register(handler) {
        var next = all.slice();
        next.push(handler);
        all = next;
    }
    function unregister(handler) {
        var next = [];
        for (var i = 0; i < all.length; i++) if (all[i] !== handler) next.push(all[i]);
        all = next;
    }
    function forTarget(target) {
        for (var i = 0; i < all.length; i++) if (all[i].target === target) return all[i];
        return null;
    }
}
