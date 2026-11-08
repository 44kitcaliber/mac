pragma Singleton
// Temporary XDG-like roots. backend-*.test.sh replaces the token with its own
// /tmp/lerp-* directory; the fake services never touch real user paths.
import QtQml

QtObject {
    readonly property string root: "__LERP_TEST_ROOT__"

    function config(relative) {
        return root + "/config/" + relative;
    }

    function cache(relative) {
        return root + "/cache/" + relative;
    }
}
