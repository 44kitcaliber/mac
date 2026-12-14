// Test stub for Quickshell.Io.FileView.
import QtQuick

QtObject {
    property string path: ""
    property bool printErrors: false
    property bool watchChanges: false
    signal loaded()
    signal loadFailed(string error)
    signal fileChanged()
    function text() { return ""; }
    function reload() {}
}
