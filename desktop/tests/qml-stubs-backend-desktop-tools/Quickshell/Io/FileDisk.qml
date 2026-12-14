pragma Singleton
// In-memory store for the fake FileView. The tool service owns no file, so
// this is only here to keep the stub module complete and free of real IO.
import QtQml

QtObject {
    property var files: ({})
    property var writes: []

    function reset() {
        files = ({});
        writes = [];
    }

    function read(path) { return files[path]; }

    function write(path, value) {
        var next = {};
        for (var k in files) next[k] = files[k];
        next[path] = String(value);
        files = next;
        var log = writes.slice();
        log.push({ path: path, text: String(value) });
        writes = log;
    }
}
