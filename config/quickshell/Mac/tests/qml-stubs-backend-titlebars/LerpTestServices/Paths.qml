pragma Singleton
// The title-bar mirrors live under the config home. The test script replaces
// the token with its own temporary directory; FileView is in-memory.
import QtQml

QtObject {
    readonly property string configHome: "__LERP_TEST_CONFIG_DIR__"

    function config(relative) {
        return configHome + "/" + relative;
    }
}
