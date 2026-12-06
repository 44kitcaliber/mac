// Offscreen smoke: Dock style settings reach the Dock's BackdropShape (what the compositor gets
// through lerp-blur-v1 set_material / set_lens). Run by dock-glass-chrome.test.sh with stub UI,
// LerpCore (real DockStyle.js) and LerpSystem (recording BackdropShape) modules.
import QtQuick
import LerpCore

Item {
    id: root
    width: 800; height: 100
    property var failures: []
    property int checks: 0
    function near(a, b, m) { checks++; if (Math.abs(Number(a) - Number(b)) > 1e-6) failures.push(m + " | expected " + b + " | got " + a); }
    function eq(a, b, m) { checks++; if (a !== b) failures.push(m + " | expected " + b + " | got " + a); }

    // The Dock root properties DockGlassChrome reads (Dock.qml applySettings fills them from the store).
    QtObject {
        id: dock
        property string styleShader: "lerp"
        property string styleTint: "lerp"
        property string styleRim: "lerp"
        property real customBlur: 6
        property real customThickness: 40
        property real customBezel: 17
        property real customDispersion: 0
        property string customProfile: "squircle"
        property real customTint: -1
        property string customTintColor: ""
        property real customSaturation: -1
        property real customVeil: 0
        property real customGrain: -1
        property real customRim: -1
        property real customOutline: 0
        property real customHighlight: 0
        property bool customMenuBorder: false
        property bool dockDark: true
        property bool frostActive: false
        property bool nativeActive: true
        property real glassOpacity: 0.42
        property var bar: null
    }

    Loader {
        id: loader
        width: 800; height: 69
        onStatusChanged: if (status === Loader.Error) { root.failures.push("DockGlassChrome failed to load"); }
        Component.onCompleted: setSource(Qt.resolvedUrl("DockGlassChrome.qml"),
            { host: dock, solid: false, cornerRadius: 18, bgHeight: 69, paneColor: "black" })
    }

    function shape() {
        var c = loader.item ? loader.item.children : [];
        for (var i = 0; i < c.length; i++) if (c[i].thickness !== undefined && c[i].profile !== undefined) return c[i];
        return null;
    }

    Component.onCompleted: Qt.callLater(run)
    function run() {
        var bd = shape();
        if (!bd) { failures.push("no BackdropShape in DockGlassChrome"); finish(); return; }
        eq(bd.active, true, "shape active on native liquid");
        near(bd.blur, -1, "lerp: blur inherits"); near(bd.thickness, -1, "lerp: thickness inherits");
        near(bd.tint, -1, "lerp: tint inherits"); near(bd.rim, -1, "lerp: rim inherits"); eq(bd.profile, "inherit", "lerp: profile inherits");

        dock.styleShader = "custom"; dock.customBlur = 60; dock.customThickness = 200; dock.customBezel = 60; dock.customDispersion = 0.5; dock.customProfile = "convex";
        near(bd.blur, 60, "custom shader: blur"); near(bd.thickness, 200, "custom shader: thickness"); near(bd.bezel, 60, "custom shader: bezel");
        near(bd.dispersion, 0.5, "custom shader: dispersion"); eq(bd.profile, "convex", "custom shader: profile");
        dock.customBlur = 30;
        near(bd.blur, 30, "custom shader: a later value change still reaches the shape");

        dock.styleTint = "custom"; dock.customTint = 1; dock.customSaturation = 2; dock.customGrain = 0.5;
        near(bd.tint, 1, "custom tint: tint"); near(bd.saturation, 2, "custom tint: saturation"); near(bd.grain, 0.5, "custom tint: grain");
        dock.customTintColor = "#ff0000";
        eq(String(bd.tintColor), "#ff0000", "custom tint: colour");

        dock.styleRim = "custom"; dock.customRim = 2;
        near(bd.rim, 2, "custom rim: rim");

        dock.styleShader = "tahoe"; dock.styleTint = "tahoe"; dock.styleRim = "tahoe";
        near(bd.blur, 6, "tahoe: blur"); eq(bd.profile, "squircle", "tahoe: profile"); near(bd.dispersion, 0, "tahoe: dispersion");
        near(bd.saturation, 1.06, "tahoe: dark saturation"); near(bd.rim, -1, "tahoe: rim inherits");

        dock.styleShader = "lerp"; dock.styleTint = "lerp"; dock.styleRim = "lerp";
        near(bd.blur, -1, "back to lerp: blur"); near(bd.saturation, -1, "back to lerp: saturation"); eq(bd.profile, "inherit", "back to lerp: profile");
        finish();
    }
    function finish() {
        for (var i = 0; i < failures.length; i++) console.log("dock-glass-chrome: FAIL " + failures[i]);
        console.log("dock-glass-chrome: " + checks + " checks, " + failures.length + " failures");
        Qt.exit(failures.length ? 1 : 0);
    }
}
