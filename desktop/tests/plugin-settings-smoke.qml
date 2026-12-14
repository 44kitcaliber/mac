import QtQuick
import "../services" as Services

Item {
    id: host
    visible: false
    Services.PluginSettingsRegistry { id: registry }
    function check(value, message) { if (!value) throw new Error(message); }
    Component.onCompleted: {
        var first = registry.get("example.clock", { enabled: true });
        var second = registry.get("example.clock", { enabled: true });
        var other = registry.get("example.other", {});
        check(first !== null && first === second, "plugin hosts did not share their store");
        check(other !== first, "different plugins shared a store");
        first.set("enabled", false);
        check(second.get("enabled") === false, "settings did not reach the other host");
        first.store.loaded();
        check(second.get("enabled") === false, "file load discarded a pending change");
        check(second.get("external") === 4, "file load discarded an external value");
        console.log("plugin-settings: ok");
        Qt.quit();
    }
}
