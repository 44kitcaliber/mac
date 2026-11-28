pragma Singleton
// In-memory backing store for the fake FileView. No real file is touched; the
// write log proves the exact comma-joined list (including the empty string).
import QtQml

QtObject {
    property var files: ({})
    property var writes: []

    function reset() {
        files = ({});
        writes = [];
    }
    function read(path) {
        return Object.prototype.hasOwnProperty.call(files, path) ? files[path] : null;
    }
    function write(path, value) {
        var next = {};
        for (var key in files) next[key] = files[key];
        next[path] = String(value);
        files = next;

        var log = writes.slice();
        log.push({ path: path, text: String(value) });
        writes = log;
    }
    function writeCount(path) {
        var count = 0;
        for (var i = 0; i < writes.length; i++) if (writes[i].path === path) count++;
        return count;
    }
}
