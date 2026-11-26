import QtQuick
import LerpB5Probe 1.0

// Read-only FileView stand-in. The test process runs with
// QML_XHR_ALLOW_FILE_READ=1, so a non-empty file is read through XHR. A missing
// or empty file leaves text() empty, matching the two cases the context treats
// identically (keep the fallback version).
QtObject {
    property string path: ""
    property bool printErrors: false
    property string content: ""

    signal loaded()
    signal loadFailed(string error)

    function text() {
        return content;
    }

    function reload() {
        read();
    }

    function read() {
        Probe.call("fileview", [path]);
        if (path === "") {
            loadFailed("empty path");
            return;
        }
        var url = path.indexOf("file://") === 0 ? path : "file://" + path;
        try {
            var xhr = new XMLHttpRequest();
            xhr.open("GET", url, false);
            xhr.send();
            content = xhr.status === 200 ? xhr.responseText : "";
            loaded();
        } catch (e) {
            content = "";
            loadFailed(String(e));
        }
    }

    Component.onCompleted: read()
}
