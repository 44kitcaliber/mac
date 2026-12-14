pragma Singleton
// Recording Settings facade. DisplayService only touches dock.monitor here;
// keeping every call proves saved primary does not patch it while setPrimary
// does.
import QtQml

QtObject {
    id: settings
    property var patches: []
    property var dock: ({})

    function patch(section, values) {
        var log = patches.slice();
        log.push({ section: section, values: values });
        patches = log;

        if (section === "dock") {
            var next = {};
            for (var key in dock) next[key] = dock[key];
            for (var key2 in values) next[key2] = values[key2];
            dock = next;
        }
        return true;
    }
}
