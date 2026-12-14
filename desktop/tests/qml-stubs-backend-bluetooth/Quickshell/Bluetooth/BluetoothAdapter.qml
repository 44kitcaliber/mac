// Fake adapter. `var` fields let the smoke prove the service's strict
// `=== true` comparisons without pretending non-booleans come from BlueZ.
import QtQuick

QtObject {
    property var enabled: false
    property var discovering: false
    property string address: "00:11:22:33:44:55"
    property string name: "hci0"
    property string alias: "hci0"
    property int state: 0
    // Mirrors the real adapter model; the smoke points this at the fake
    // Bluetooth.devices collection.
    property var devices: null
}
