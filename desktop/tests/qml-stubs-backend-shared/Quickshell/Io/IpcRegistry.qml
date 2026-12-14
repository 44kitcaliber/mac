pragma Singleton
// Registry of fake IpcHandler instances. Methods declared on an IpcHandler in
// the service are dynamic QML functions; the smoke invokes them through this
// registry exactly as the shell IPC would.
import QtQml

QtObject {
    property var handlers: []

    function add(handler) {
        var next = handlers.slice();
        next.push(handler);
        handlers = next;
    }

    function remove(handler) {
        var next = [];
        for (var i = 0; i < handlers.length; i++)
            if (handlers[i] !== handler) next.push(handlers[i]);
        handlers = next;
    }

    function byTarget(target) {
        for (var i = 0; i < handlers.length; i++)
            if (handlers[i].target === target) return handlers[i];
        return null;
    }
}
