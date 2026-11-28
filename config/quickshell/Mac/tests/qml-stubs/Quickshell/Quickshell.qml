pragma Singleton
// Test stub for the Quickshell base singleton.
//
// The offscreen page smoke has no Quickshell process. Pages that only need
// Quickshell.env()/execDetached() load against this file; it proves the page
// QML instantiates, not that the Quickshell API is compatible.
import QtQuick

QtObject {
    // Values returned by env(); tests replace the whole map.
    property var vars: ({})
    // The offscreen harness has no real screens.
    property var screens: []
    function env(name) {
        var value = vars ? vars[name] : undefined;
        return value === undefined || value === null ? "" : String(value);
    }
    function execDetached(program) { return; }
    function iconPath(icon, check) { return ""; }
}
