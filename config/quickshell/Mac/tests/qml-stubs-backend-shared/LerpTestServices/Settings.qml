pragma Singleton
// Recording Settings facade. It keeps the bar section writable and merges
// patches into it, so readonly bindings in the service update exactly as they
// do against the real store. No file is read or written.
import QtQml

QtObject {
    id: settings
    property var bar: ({})
    property bool ready: true
    property var patches: []

    function patch(section, values) {
        var log = patches.slice();
        log.push({ section: String(section), values: values });
        patches = log;

        if (section === "bar") {
            var next = {};
            for (var key in bar) next[key] = bar[key];
            for (var added in values) next[added] = values[added];
            bar = next;
        }
        return true;
    }
}
