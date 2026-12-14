pragma Singleton
// In-memory file store for the fake FileView. No real file is touched.
import QtQml

QtObject {
    property var files: ({})
    property var views: []

    function reset(initial) {
        files = initial || ({});
    }

    function has(path) {
        return Object.prototype.hasOwnProperty.call(files, path);
    }

    function read(path) {
        return has(path) ? files[path] : null;
    }

    function write(path, value) {
        var next = {};
        for (var key in files) next[key] = files[key];
        next[path] = String(value);
        files = next;
    }

    function remove(path) {
        var next = {};
        for (var key in files) if (key !== path) next[key] = files[key];
        files = next;
    }

    function register(view) {
        views.push(view);
    }

    function unregister(view) {
        var i = views.indexOf(view);
        if (i >= 0) views.splice(i, 1);
    }
}
