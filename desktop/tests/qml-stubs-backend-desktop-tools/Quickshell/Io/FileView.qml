// Fake Quickshell.Io.FileView. The tool service does not read or write any
// file; this inert type keeps the stub module complete for a rewrite that
// might legitimately need one.
import QtQml

QtObject {
    property string path: ""
    property bool printErrors: false
    property bool watchChanges: false
    property string currentText: ""

    signal loaded()
    signal loadFailed(string error)
    signal fileChanged()

    function text() { return currentText; }
    function setText(value) {
        currentText = String(value);
        FileDisk.write(path, currentText);
    }
    function reload() {
        if (!FileDisk.files.hasOwnProperty(path)) {
            loadFailed("missing: " + path);
            return;
        }
        currentText = String(FileDisk.read(path));
        loaded();
    }
}
