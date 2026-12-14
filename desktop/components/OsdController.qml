import QtQuick
import Quickshell
import Lerp.Core

Scope {
    id: ctrl

    property bool ready: false
    property bool visible: false
    property string kind: "volume"
    property real value: 0
    property string label: ""
    property string icon: ""
    property var quietUntil: ({})

    // Shell-driven changes open a short quiet window so only hardware keys trigger the OSD.
    function quiet(kind, ms) {
        var bucket = kind === "brightness" ? "brightness" : "audio";
        var prev = quietUntil[bucket] || 0;
        quietUntil[bucket] = Math.max(prev, Date.now() + ms);
    }

    function show(kind, value, label, icon) {
        if (!ready) return;
        var bucket = kind === "brightness" ? "brightness" : ((kind === "volume" || kind === "mic") ? "audio" : "");
        if (bucket !== "" && Date.now() < (quietUntil[bucket] || 0)) return;
        if (kind === "volume") AppHelpers.playSound("pop", 0.55 + 0.45 * Math.max(0, Math.min(1, value)));
        ctrl.kind = kind;
        ctrl.icon = icon || "";
        ctrl.label = label || "";
        ctrl.value = value !== undefined && value !== null && isFinite(value) && value >= 0 ? Math.max(0, Math.min(1, value)) : -1;
        ctrl.visible = true;
        hideTimer.restart();
    }

    Timer { id: hideTimer; interval: 1500; onTriggered: ctrl.visible = false }
    Timer { interval: 1200; running: true; repeat: false; onTriggered: ctrl.ready = true }
}
