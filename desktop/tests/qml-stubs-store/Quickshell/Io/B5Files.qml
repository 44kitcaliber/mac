pragma Singleton
// Registry of fake FileViews and of any write attempted through them.
import QtQuick

QtObject {
    property var views: []
    property var writes: []

    function register(view) {
        if (views.indexOf(view) >= 0) return;
        var next = views.slice();
        next.push(view);
        views = next;
    }
    function unregister(view) {
        var next = [];
        for (var i = 0; i < views.length; i++)
            if (views[i] !== view) next.push(views[i]);
        views = next;
    }
    function noteWrite(kind) {
        var next = writes.slice();
        next.push(kind);
        writes = next;
    }
    function resetWrites() { writes = []; }
    function all() { return views.slice(); }
    function last() { return views.length > 0 ? views[views.length - 1] : null; }
}
