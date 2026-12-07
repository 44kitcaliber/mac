pragma Singleton
import QtQuick

QtObject {
    property bool active: false
    function start(paths, icon, tag, size) { return "none"; }
}
