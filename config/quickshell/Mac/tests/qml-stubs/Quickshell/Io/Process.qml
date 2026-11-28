// Test stub for Quickshell.Io.Process: properties and signals only. It never
// spawns a command, so page load tests do not touch the machine.
import QtQuick

QtObject {
    property var command: []
    property bool running: false
    property var stdout: null
    property var stderr: null
    property int exitCode: 0
    signal exited(int code, int status)
}
