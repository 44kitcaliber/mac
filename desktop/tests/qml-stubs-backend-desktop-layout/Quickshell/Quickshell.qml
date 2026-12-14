pragma Singleton
// Minimal screen source for the desktop layout smoke. Screens are plain
// name-bearing objects, exactly what DesktopLayout's primary screen selection
// reads. No compositor and no shell are involved.
import QtQml

QtObject {
    property var screens: [{ name: "DP-1" }, { name: "HDMI-1" }]
    property var calls: []

    function env(name) {
        if (name === "HOME") return "/tmp/lerp-desktop-layout-home";
        return "";
    }

    function reset() {
        screens = [{ name: "DP-1" }, { name: "HDMI-1" }];
        calls = [];
    }
}
