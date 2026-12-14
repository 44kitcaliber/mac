pragma Singleton
// The test script substitutes its own /tmp/lerp-* directory. FileView is faked,
// so the path is an identifier; no directory needs to exist.
import QtQml

QtObject {
    readonly property string configHome: "__LERP_TEST_CONFIG_DIR__"

    function config(relative) {
        return configHome + "/" + relative;
    }
}
