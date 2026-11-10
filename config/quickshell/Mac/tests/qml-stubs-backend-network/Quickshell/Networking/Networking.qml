pragma Singleton
// Fake Quickshell.Networking. Devices and radio state are writable so the
// services can be driven through every branch without NetworkManager.
import QtQuick

QtObject {
    property var devices: null
    property var wifiEnabled: false
    property var wifiHardwareEnabled: true
    property var backend: NetworkBackendType.None
    property int connectivity: 0
    property int wifiWrites: 0

    onWifiEnabledChanged: wifiWrites++
}
