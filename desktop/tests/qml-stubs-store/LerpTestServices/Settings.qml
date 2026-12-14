pragma Singleton
import QtQuick

// Inert shell-facade double. It has no write path to a file; a call is only
// recorded so the smoke can prove the app never tries to become a second writer.
QtObject {
    property var appearance: ({})
    property var glass: ({})
    property var bar: ({})
    property var dock: ({})
    property var widgets: ({})
    property var tokens: ({})
    property var plugins: ({})
    property var titlebars: ({})
    property var calls: []

    function get(section, key) { return undefined; }
    function set(section, key, value) {
        var next = calls.slice();
        next.push(["set", section, key, value]);
        calls = next;
        return false;
    }
}
