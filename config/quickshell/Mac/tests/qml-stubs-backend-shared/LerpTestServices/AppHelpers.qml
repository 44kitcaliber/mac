pragma Singleton
// Recording AppHelpers. Lookup tables are writable fixtures; every detached
// shell command and icon request is captured for the smoke to assert.
import QtQml

QtObject {
    readonly property string logoPath: "__LERP_TEST_ROOT__/lerp-logo.svg"
    property var apps: ({})
    property var kinds: ({})
    property var shCalls: []
    property var runCalls: []
    property var fmCalls: []
    property var iconCalls: []

    function lookup(id) {
        var key = String(id);
        return Object.prototype.hasOwnProperty.call(apps, key) ? apps[key] : null;
    }

    function iconSrc(name) {
        var key = String(name === undefined || name === null ? "" : name);
        var log = iconCalls.slice();
        log.push(key);
        iconCalls = log;
        return "icon://" + key;
    }

    function appKind(id) {
        var key = String(id);
        return Object.prototype.hasOwnProperty.call(kinds, key) ? String(kinds[key]) : "";
    }

    function keysCommand(mods, key, targetAddress) {
        var chord = "";
        if (mods !== undefined && mods !== null) {
            for (var i = 0; i < mods.length; i++) chord += (i === 0 ? "" : "+") + String(mods[i]);
        }
        return ["lerp-keys", chord, String(key), String(targetAddress)];
    }

    function sh(command) {
        var next = shCalls.slice();
        next.push(String(command));
        shCalls = next;
    }

    function openInFileManager(path) {
        var next = fmCalls.slice();
        next.push(String(path));
        fmCalls = next;
    }

    function run(argv) {
        var copy = [];
        for (var i = 0; i < argv.length; i++) copy.push(argv[i]);
        var next = runCalls.slice();
        next.push(copy);
        runCalls = next;
    }
}
