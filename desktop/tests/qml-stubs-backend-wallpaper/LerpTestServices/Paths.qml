pragma Singleton
// The wallpaper service only asks Paths for the setwall helper. The test script
// replaces the token with its own temporary config directory.
import QtQml

QtObject {
    readonly property string configHome: "__LERP_TEST_CONFIG_DIR__"

    function config(relative) {
        return configHome + "/" + relative;
    }
}
