// Fake Quickshell FileView over FileDisk. A missing path emits loadFailed and
// leaves the previous text alone, like a failed real load.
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

    function text() {
        return currentText;
    }

    function reload() {
        if (!FileDisk.has(path)) {
            loadFailed("missing: " + path);
            return;
        }
        currentText = FileDisk.read(path);
        loaded();
    }

    Component.onCompleted: FileDisk.register(view)
    Component.onDestruction: FileDisk.unregister(view)
}
