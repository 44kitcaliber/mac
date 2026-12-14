pragma Singleton
// XDG path facade for the GlassPolicy smoke. The policy never reads it; it is
// present so the service module shape matches the shell's LerpTestServices.
import QtQuick

QtObject {
    readonly property string configHome: "/tmp/lerp-backend-glass-policy"

    function config(relative) {
        return configHome + "/" + relative;
    }
}
