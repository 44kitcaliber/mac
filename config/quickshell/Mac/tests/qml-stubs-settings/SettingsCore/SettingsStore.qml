pragma Singleton
import QtQuick

// Fixture for the unversioned SettingsCore import in the Settings-writer smoke.
// Its public Q_PROPERTY surface mirrors settings-core/src/SettingsStore.h:34-48.
QtObject {
    id: root

    readonly property string configHome: "/tmp"
    readonly property string path: "/tmp/config.json"
    readonly property int schemaVersion: 4
    readonly property bool ready: true
    property int _generation: 1
    readonly property int generation: _generation
    readonly property var appearance: ({})
    readonly property var glass: ({})
    readonly property var bar: ({})
    readonly property var dock: ({})
    readonly property var widgets: ({})
    readonly property var tokens: ({})
    readonly property var plugins: ({})
    readonly property var titlebars: ({})
    readonly property var diagnostics: []
    // The real store emits changed() after a load/patch changes values. The
    // fixture sections are constant, so this test hook bumps generation the
    // same way a reload would.
    signal changed()
    function notifyChangedForTest() {
        root._generation++;
        root.changed();
    }
    function get(section, key) { return undefined; }
    function reload() { return true; }
    function forScreen(section, screen) { return ({}); }
    function globalOnly(section) { return []; }
    function monitorPath(screen) { return ""; }
    function defaults(section) { return ({}); }
}
