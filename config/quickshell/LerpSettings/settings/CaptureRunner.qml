import QtQuick
import Quickshell
import UI
import "SettingsRegistry.js" as Registry

// Offscreen route screenshot capture (tools/capture.sh).
Item {
    id: runner
    required property var window
    readonly property string outDir: Quickshell.env("LERP_SETTINGS_CAPTURE") || ""
    readonly property var routeIds: {
        var spec = Quickshell.env("LERP_SETTINGS_CAPTURE_ROUTES") || "all";
        if (spec !== "all") return spec.split(",").filter(Boolean);
        return Registry.routes.filter(r => r.component || Registry.isHub(r.id)).map(r => r.id);
    }
    property int index: -1
    readonly property int settleMs: Number(Quickshell.env("LERP_SETTINGS_CAPTURE_SETTLE") || 900)

    function next() {
        index++;
        if (index >= routeIds.length) { console.log("[capture] done"); Qt.quit(); return; }
        console.log("[capture] route", routeIds[index]);
        window.openRoute(routeIds[index]);
        settle.restart();
    }
    Timer {
        id: settle
        interval: runner.settleMs
        onTriggered: {
            var id = runner.routeIds[runner.index];
            var item = runner.window.contentItem;
            var k = Number(Quickshell.env("LERP_SETTINGS_CAPTURE_SCALE") || 1);
            var ok = item.grabToImage(function(result) {
                result.saveToFile(runner.outDir + "/" + id + ".png");
                runner.next();
            }, Qt.size(Math.round(item.width * k), Math.round(item.height * k)));
            if (!ok) { console.warn("[capture] grab failed", id); runner.next(); }
        }
    }
    Timer { interval: 1500; running: runner.outDir !== ""; onTriggered: runner.next() }
}
