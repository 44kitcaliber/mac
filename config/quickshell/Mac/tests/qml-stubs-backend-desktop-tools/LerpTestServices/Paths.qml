pragma Singleton
// The test script substitutes its own /tmp/lerp-* directory. The tool service
// owns no file store; the path is here so a rewrite cannot create one unseen.
import QtQml

QtObject {
    readonly property string configHome: "__LERP_TEST_CONFIG_DIR__"

    function config(relative) {
        return configHome + "/" + relative;
    }

    function fromFileUrl(u) {
        return decodeURIComponent(String(u || "").replace(/^file:\/\//, ""));
    }

    function asset(name) {
        return fromFileUrl(Qt.resolvedUrl("assets/" + name));
    }
}
