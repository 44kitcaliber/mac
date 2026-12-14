pragma Singleton
// Recording Settings facade for the title-bar smoke. It exposes exactly the
// surface the service uses: titlebars.hidden/forced, appearance.trafficLights,
// generation and patch. patch() merges the arrays as the store would, without
// bumping generation; tests request a generation change explicitly.
import QtQml

QtObject {
    id: settings
    property bool ready: true
    property int generation: 0
    property var titlebars: ({ hidden: [], forced: [] })
    property var appearance: ({ trafficLights: "liquid" })
    property var patches: []

    function patch(section, values) {
        var log = patches.slice();
        log.push({ section: section, values: values });
        patches = log;

        if (section === "titlebars") {
            var next = {};
            for (var key in titlebars) next[key] = titlebars[key];
            for (var key2 in values) next[key2] = values[key2];
            titlebars = next;
        }
        return true;
    }
}
