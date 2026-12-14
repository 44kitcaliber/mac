pragma Singleton
// In-memory file store for the fake FileView. No real file is touched.
// `writes` records every write so a test can prove a parse failure did not
// overwrite the user's desktop.json; reload()/notify() drive the consumer's
// load and watch paths.
import QtQml

QtObject {
    id: disk
    property var files: ({})
    property var views: []
    property var writes: []

    function reset(initial) {
        files = initial || ({});
        writes = [];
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

        var log = writes.slice();
        log.push({ path: path, text: String(value) });
        writes = log;
    }

    function remove(path) {
        var next = {};
        for (var key in files) if (key !== path) next[key] = files[key];
        files = next;
    }

    function register(view) {
        if (views.indexOf(view) < 0) views.push(view);
    }

    function unregister(view) {
        var i = views.indexOf(view);
        if (i >= 0) views.splice(i, 1);
    }

    function notify(path) {
        var copy = views.slice();
        for (var i = 0; i < copy.length; i++)
            if (copy[i].path === path && copy[i].watchChanges === true)
                copy[i].fileChanged();
    }

    function reload(path) {
        var copy = views.slice();
        for (var i = 0; i < copy.length; i++)
            if (copy[i].path === path) copy[i].reload();
    }
}
