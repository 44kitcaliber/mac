pragma Singleton
import QtQuick

QtObject {
    function fromFileUrl(u) { return decodeURIComponent(String(u || "").replace(/^file:\/\//, "")); }
    function asset(name) { return fromFileUrl(Qt.resolvedUrl("assets/" + name)); }
    function bin(name) { return "/tmp/lerp-test-home/.local/bin/" + name; }
    function data(name) { return "/tmp/lerp-test-home/.local/share/" + name; }
}
