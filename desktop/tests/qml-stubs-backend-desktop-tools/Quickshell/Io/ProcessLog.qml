pragma Singleton
// Registry of every fake Process so the smoke can find the search, recent and
// hyprsunset processes without relying on object ids in the service.
import QtQml

QtObject {
    property var instances: []

    function register(process) {
        if (instances.indexOf(process) < 0) {
            var next = instances.slice();
            next.push(process);
            instances = next;
        }
    }

    function clear() {
        for (var i = 0; i < instances.length; i++) {
            instances[i].invocations = [];
            instances[i].starts = 0;
            instances[i].stops = 0;
        }
    }

    function byPrefix(prefix) {
        for (var i = 0; i < instances.length; i++)
            if (instances[i].command && instances[i].command.length > 0
                && instances[i].command[0] === prefix)
                return instances[i];
        return null;
    }

    function bySuffix(suffix) {
        for (var i = 0; i < instances.length; i++) {
            var c = instances[i].command;
            if (c && c.length > 1 && String(c[1]).indexOf(suffix) >= 0) return instances[i];
        }
        return null;
    }
}
