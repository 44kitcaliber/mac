pragma Singleton
// Recording Settings facade for the wallpaper smoke. It mirrors the shell
// facade surface the service uses: bar, ready, generation and patch. patch()
// updates bar so later reloads observe what the service wrote, but it does not
// bump generation unless the test asks for a store reload.
import QtQml

QtObject {
    id: settings
    property bool ready: false
    property int generation: 0
    property var bar: ({})
    property var glass: ({})
    property var titlebars: ({ hidden: [], forced: [] })
    property var appearance: ({ trafficLights: "liquid" })
    property var patches: []

    function patch(section, values) {
        var log = patches.slice();
        log.push({ section: section, values: values });
        patches = log;

        if (section === "bar") {
            var next = {};
            for (var key in bar) next[key] = bar[key];
            for (var key2 in values) next[key2] = values[key2];
            bar = next;
        }
        return true;
    }
}
