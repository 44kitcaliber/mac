// Fake Quickshell.Io.FileView backed by FileDisk.
//
// A missing path emits loadFailed and leaves the last text alone, matching the
// consumer's expectation that a missing desktop.json leaves its in-memory
// places in place. The first load is deferred through TestClock so it runs
// after the place store has been wired, like the real asynchronous load.
import QtQml
import QtQuick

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
        if (!FileDisk.has(path)) {
            loadFailed("missing: " + path);
            return;
        }
        currentText = FileDisk.read(path);
        loaded();
    }

    Component.onCompleted: {
        FileDisk.register(view);
        TestClock.defer(function() { view.reload(); });
    }

    Component.onDestruction: FileDisk.unregister(view)
}
