pragma Singleton
// Recording Settings facade for the desktop layout smoke. The layout module
// never reads Settings; the smoke uses this to model the Dock facade's
// per-screen overlay (forScreen) and to prove lite policy is consumer-owned.
import QtQml

QtObject {
    id: settings
    property var bar: ({ profile: "full", reduceTransparency: false })
    property var dock: ({ desktopIconSize: 64, desktopIcons: true })
    property var overlays: ({})
    property int generation: 1
    property var calls: []

    function forScreen(section, screenName) {
        var out = {};
        if (section !== "dock") return out;
        var global = dock || {};
        for (var k in global) out[k] = global[k];
        var overlay = (overlays && overlays[screenName]) ? overlays[screenName] : {};
        for (var o in overlay) out[o] = overlay[o];
        // The real facade adds metadata; the layout module must ignore it.
        out._screen = screenName;
        out._overlay = overlay;
        out._globalOnly = ({});
        return out;
    }

    function set(section, key, value) {
        var next = calls.slice();
        next.push({ section: section, key: key, value: value });
        calls = next;
        if (section === "bar") {
            var barNext = {};
            var barNow = bar || {};
            for (var b in barNow) barNext[b] = barNow[b];
            barNext[key] = value;
            bar = barNext;
        }
        if (section === "dock") {
            var dockNext = {};
            var dockNow = dock || {};
            for (var d in dockNow) dockNext[d] = dockNow[d];
            dockNext[key] = value;
            dock = dockNext;
        }
        generation++;
        return true;
    }

    function reset() {
        bar = ({ profile: "full", reduceTransparency: false });
        dock = ({ desktopIconSize: 64, desktopIcons: true });
        overlays = ({});
        generation = 1;
        calls = [];
    }
}
