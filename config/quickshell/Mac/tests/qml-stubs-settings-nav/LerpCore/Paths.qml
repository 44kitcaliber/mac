pragma Singleton
import QtQuick

QtObject {
    function fromFileUrl(u) { return decodeURIComponent(String(u || "").replace(/^file:\/\//, "")); }
    function asset(name) { return fromFileUrl(Qt.resolvedUrl("assets/" + name)); }
}
