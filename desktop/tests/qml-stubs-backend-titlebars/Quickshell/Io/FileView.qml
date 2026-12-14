// Fake Quickshell FileView: setText records the text in FileDisk. The service
// only writes these two mirror files, so there is no asynchronous initial load
// to fake.
import QtQml

QtObject {
    id: view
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
        currentText = FileDisk.read(path) || "";
        loaded();
    }
}
