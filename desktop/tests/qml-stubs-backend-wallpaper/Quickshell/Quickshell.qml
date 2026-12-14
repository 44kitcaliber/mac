pragma Singleton
// Quickshell.env is the only global the wallpaper service reads. The home
// directory is settable so path expansion can be asserted without the host.
import QtQml

QtObject {
    property string home: "/tmp/lerp-test"

    function env(name) {
        return name === "HOME" ? home : "";
    }
}
