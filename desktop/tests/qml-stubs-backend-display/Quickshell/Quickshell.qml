pragma Singleton
// DisplayService does not read Quickshell globals, but the import must resolve.
import QtQml

QtObject {
    function env(name) { return ""; }
}
