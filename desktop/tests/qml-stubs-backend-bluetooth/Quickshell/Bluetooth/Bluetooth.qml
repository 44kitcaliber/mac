pragma Singleton
// Fake Quickshell.Bluetooth root for the offscreen service smoke.
//
// `defaultAdapter` is writable so a test can remove the adapter. `devices`
// is a real ListModel with one object role, so both `devices.values` and
// `Instantiator { model: Bluetooth.devices }` see the live fake device objects.
import QtQuick

QtObject {
    id: root
    property var defaultAdapter: null
    readonly property BluetoothDeviceCollection devices: BluetoothDeviceCollection {
        id: devices
    }
}
