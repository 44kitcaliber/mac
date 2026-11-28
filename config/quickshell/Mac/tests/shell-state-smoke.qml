import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../services"

Item {
    id: host
    visible: false
    property var state: null

    function check(ok, message) {
        if (!ok) throw new Error(message);
    }

    Component.onCompleted: {
        var c = Qt.createComponent("../services/ShellState.qml");
        check(c.status === Component.Ready, c.errorString());
        state = c.createObject(host, { gaming: false, windowCapture: true });
        check(state !== null, "ShellState failed to instantiate");
        check(!state.captureHold && !state.previewHold && !state.glassHold && !state.barHold,
              "capture holds must start clear");
        check(!state.wantQuiet, "quiet mode should start off without a recording or a share");
        check(Hyprland.toplevels.values.length === 1, "fake Hyprland toplevel is missing");
        check(Hyprland.monitors.values.length === 1, "fake Hyprland monitor is missing");
        state.geometrySnapshot();
        check(state.monData.length === 1 && state.monData[0].name === "TEST-1",
              "geometrySnapshot did not publish the fake monitor");
        check(state.glassClients.length === 1 && state.glassClients[0].address === "0xabc123",
              "geometrySnapshot did not publish the fake toplevel");
        check(state.tlState.map["abc123"] !== undefined, "fake toplevel was not seeded");
        Hyprland.rawEvent({ name: "openwindow", data: "0xabc123" });
        check(state.churn, "openwindow did not set window churn");
        check(state.captureHold, "window churn does not pause previews");
        check(!state.glassHold && !state.barHold, "window churn should leave glass running by default");
        state.churn = false;
        Quickshell.vars = ({ LERP_CHURNPAUSE: "1" });
        state.churn = true;
        check(state.glassHold && state.barHold, "LERP_CHURNPAUSE=1 did not pause glass and bar on churn");
        Quickshell.vars = ({});
        state.storm = true;
        check(state.glassHold && state.previewHold, "capture failure storm does not pause streams");
        Hyprland.rawEvent({ name: "closewindow", data: "0xabc123" });
        check(state.closingWins["abc123"] === true, "closewindow did not record the closing window");
        state.churn = false;
        state.storm = false;
        check(!state.captureHold && !state.previewHold && !state.glassHold && !state.barHold,
              "the churn and storm holds did not clear before testing game mode");
        state.gaming = true;
        check(state.captureHold && state.previewHold && state.glassHold && state.barHold,
              "game mode did not pause captures, previews and glass");
        state.gaming = false;
        check(!state.captureHold && !state.previewHold && !state.glassHold && !state.barHold,
              "game mode holds did not clear");
        console.log("shell-state: ok");
        Qt.quit();
    }
}
