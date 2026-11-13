import QtQuick
import Quickshell.Io

Item {
    id: picker

    readonly property bool running: proc.running
    property var _cb: null

    signal picked(string path)

    width: 0
    height: 0

    function pick(cb) {
        if (proc.running) return;
        _cb = cb || null;
        proc.buf = "";
        proc.running = true;
    }

    Process {
        id: proc
        property string buf: ""
        command: [
            "sh", "-c",
            "if command -v kdialog >/dev/null 2>&1; then exec kdialog --getexistingdirectory \"$HOME\"; "
            + "elif command -v zenity >/dev/null 2>&1; then exec zenity --file-selection --directory --filename=\"$HOME/\"; "
            + "elif command -v yad >/dev/null 2>&1; then exec yad --file --directory --filename=\"$HOME/\"; fi"
        ]
        stdout: SplitParser { splitMarker: ""; onRead: data => proc.buf += data }
        onExited: code => {
            var p = proc.buf.trim();
            var cb = picker._cb;
            proc.buf = "";
            picker._cb = null;
            if (code === 0 && p !== "") {
                picker.picked(p);
                if (cb) cb(p);
            }
        }
    }
}
