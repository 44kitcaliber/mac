// Recording FileView double for the B5 plugin-settings harness.
//
// No filesystem is touched. Tests set the document and drive loaded(),
// loadFailed() and fileChanged() by hand. Any write through the view is a hard
// failure: it is recorded in B5Files.writes so the smoke can assert the app is
// not the plugin-file writer.
import QtQml

QtObject {
    id: view
    property string path: ""
    property bool printErrors: false
    property bool watchChanges: false
    property string doc: ""
    property int reloads: 0
    property bool failReload: false
    property var writes: []

    signal loaded()
    signal loadFailed(string error)
    signal fileChanged()

    Component.onCompleted: B5Files.register(view)
    Component.onDestruction: B5Files.unregister(view)

    function text() { return doc; }
    function load(value) { doc = String(value); loaded(); }
    function fail(message) { loadFailed(message === undefined ? "missing" : String(message)); }
    function change(value) { doc = String(value); fileChanged(); }
    function reload() {
        reloads++;
        if (failReload) {
            failReload = false;
            fail("reload failed");
            return;
        }
        loaded();
    }
    function setText(value) { _write("setText", value); }
    function save() { _write("save", ""); }
    function writeFile(value) { _write("writeFile", value); }
    function write(value) { _write("write", value); }
    function _write(kind, value) {
        var next = writes.slice();
        next.push([kind, value]);
        writes = next;
        B5Files.noteWrite(kind);
    }
}
