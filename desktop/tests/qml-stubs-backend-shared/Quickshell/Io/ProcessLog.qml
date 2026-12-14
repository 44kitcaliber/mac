pragma Singleton
// Registry of the fake processes declared by the service singletons. The
// smoke finds a process by its argv instead of relying on private object ids.
import QtQml

QtObject {
    property var processes: []

    function register(process) {
        var next = processes.slice();
        next.push(process);
        processes = next;
    }

    function all() {
        return processes.slice();
    }
}
