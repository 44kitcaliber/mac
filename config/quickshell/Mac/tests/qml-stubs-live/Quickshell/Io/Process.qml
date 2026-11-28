// Fake Process for the DockFacade live smoke: the only command it answers is
// the `live displays` query, which returns the canned Quickshell.displaysReply
// JSON. It never starts a process, touches hyprctl or reads the machine.
import QtQuick
import Quickshell

QtObject {
    id: proc

    property var command: []
    property bool running: false
    property var stdout: null
    property var stderr: null
    property int exitCode: 0
    signal exited(int code, int status)

    onRunningChanged: {
        if (!proc.running) return;
        var args = proc.command || [];
        var isDisplays = args.length >= 7 && args[4] === "call" && args[5] === "live"
            && args[6] === "displays";
        var isPins = args.length >= 7 && args[4] === "call" && args[5] === "dock"
            && args[6] === "pinDetails";
        var isWidgets = args.length >= 7 && args[4] === "call" && args[5] === "widgets"
            && args[6] === "snapshot";
        var out = isDisplays ? JSON.stringify(Quickshell.displaysReply)
                             : isPins ? JSON.stringify(Quickshell.pinsReply)
                             : isWidgets ? JSON.stringify(Quickshell.widgetsReply) : "{}";
        if (proc.stdout && proc.stdout.text !== undefined) {
            proc.stdout.text = out;
            if (proc.stdout.streamFinished) proc.stdout.streamFinished();
        }
        proc.exitCode = 0;
        proc.exited(proc.exitCode, 0);
        proc.running = false;
    }
}
