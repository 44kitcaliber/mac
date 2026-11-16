pragma Singleton
// Recording Settings facade for the desktop tools smoke. `set` updates the
// bar object so the service's derived readonly properties change exactly as
// they would with the real store, unless setResult is false (write rejected).
import QtQml

QtObject {
    id: settings
    property var bar: ({ nightTemp: 4000, nightOn: false, keepAwake: false })
    property var dock: ({})
    property int generation: 1
    property var calls: []
    property bool setResult: true

    function set(section, key, value) {
        var next = calls.slice();
        next.push({ section: section, key: key, value: value });
        calls = next;
        if (!setResult) return false;
        if (section === "bar") {
            var b = {};
            var now = bar || {};
            for (var k in now) b[k] = now[k];
            b[key] = value;
            bar = b;
        }
        if (section === "dock") {
            var d = {};
            var dockNow = dock || {};
            for (var dk in dockNow) d[dk] = dockNow[dk];
            dock = d;
        }
        generation++;
        return true;
    }

    function forScreen(section, screenName) {
        var out = {};
        if (section !== "bar" && section !== "dock") return out;
        var source = section === "bar" ? (bar || {}) : (dock || {});
        for (var k in source) out[k] = source[k];
        out._screen = screenName;
        return out;
    }

    function reset() {
        bar = ({ nightTemp: 4000, nightOn: false, keepAwake: false });
        dock = ({});
        generation = 1;
        calls = [];
        setResult = true;
    }
}
