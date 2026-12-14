pragma Singleton
// Switcher focus recorder used by MenuService window rows. The real
// SwitcherService replaces this file in the switcher harness.
import QtQml

QtObject {
    property var focusCalls: []

    function focus(address, workspace, className) {
        var next = focusCalls.slice();
        next.push([String(address), workspace, String(className)]);
        focusCalls = next;
    }
}
