pragma Singleton
// TitleBars reads no Quickshell global, but the import must resolve.
import QtQml

QtObject {
    function env(name) { return name === "HOME" ? "/tmp/lerp-test" : ""; }
}
