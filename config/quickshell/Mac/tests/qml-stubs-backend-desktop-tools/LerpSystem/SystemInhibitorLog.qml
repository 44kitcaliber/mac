pragma Singleton
// Registry of fake SystemInhibitor instances, so the smoke can read `active`
// and inject `error` without a service object id.
import QtQml

QtObject {
    property var instances: []

    function register(inhibitor) {
        if (instances.indexOf(inhibitor) < 0) {
            var next = instances.slice();
            next.push(inhibitor);
            instances = next;
        }
    }

    function unregister(inhibitor) {
        var i = instances.indexOf(inhibitor);
        if (i >= 0) instances.splice(i, 1);
    }

    function reset() {
        for (var i = 0; i < instances.length; i++) instances[i].error = "";
    }

    function first() {
        return instances.length > 0 ? instances[0] : null;
    }
}
