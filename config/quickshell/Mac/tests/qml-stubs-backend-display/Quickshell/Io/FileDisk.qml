pragma Singleton
// In-memory file store for the fake FileView. No real file is ever touched.
// `writes` records every write so a test can prove a corrupt file is not
// overwritten; `reload()` re-emits loaded for the service's FileView.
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
        views.push(view);
    }

    function unregister(view) {
        var i = views.indexOf(view);
        if (i >= 0) views.splice(i, 1);
    }

    function notify(path) {
        // Like a real file watcher: only a view that opted into watchChanges
        // receives the event. A view that does not watch sees nothing until
        // reload() is called explicitly.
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
