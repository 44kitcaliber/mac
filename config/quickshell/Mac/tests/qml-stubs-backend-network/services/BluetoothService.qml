pragma Singleton
import QtQuick

QtObject {
    property bool on: false
    function stopScan() {}
    function setPowered(v) { on = !!v; }
}
