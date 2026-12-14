pragma Singleton
// Writable Settings facade for the GlassPolicy smoke. glass/bar replace whole
// sections and generation bumps after every change, mirroring the store's
// notification contract. defaultGlass owns the defaults; the policy must not
// keep a second copy. set/patch only record writes, so a test can prove the
// policy never mutates Settings.
import QtQuick

QtObject {
    property var defaults: ({
        enabled: true,
        style: "liquid",
        blurEnabled: true,
        reduceTransparency: false,
        opacity: 0.42,
        rim: 0.45,
        grain: 0.015,
        liquid: 1.0,
        blur: 5,
        windowBlur: 40,
        tintColor: "auto",
        liveWindows: true
    })
    readonly property var defaultBar: ({ profile: "full", darkMode: false })

    property var glass: ({
        enabled: true,
        style: "liquid",
        blurEnabled: true,
        reduceTransparency: false,
        opacity: 0.42,
        rim: 0.45,
        grain: 0.015,
        liquid: 1.0,
        blur: 5,
        windowBlur: 40,
        tintColor: "auto",
        liveWindows: true
    })
    property var bar: ({ profile: "full", darkMode: false })
    property int generation: 0
    property var writes: []

    function defaultGlass() {
        return defaults;
    }

    function resolveGlassMode(g, profile) {
        if (!g || g.enabled === false) return "none";
        if (g.blurEnabled === false) return "none";
        if (g.reduceTransparency === true) return "frost";
        if (profile === "lite") return "frost";
        if (g.style === "frost") return "frost";
        return "liquid";
    }

    function glassMode() {
        var b = bar;
        var profile = b && b.profile !== undefined ? b.profile : "full";
        return resolveGlassMode(glass, profile);
    }

    function apply(g, b) {
        glass = g;
        if (b !== undefined) bar = b;
        generation++;
    }

    function setGlass(key, value) {
        var next = {};
        var current = glass || ({});
        for (var k in current) next[k] = current[k];
        next[key] = value;
        glass = next;
        generation++;
    }

    function setBar(key, value) {
        var next = {};
        var current = bar || ({});
        for (var k in current) next[k] = current[k];
        next[key] = value;
        bar = next;
        generation++;
    }

    function set(section, key, value) {
        writes = writes.concat([[section, key, value]]);
        return false;
    }

    function patch(section, values) {
        writes = writes.concat([[section, values]]);
        return false;
    }

    function resetWrites() {
        writes = [];
    }
}
