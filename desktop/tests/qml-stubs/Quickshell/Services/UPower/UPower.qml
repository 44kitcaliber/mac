pragma Singleton
// Test stub for Quickshell.Services.UPower.
//
// Mirrors the real singleton's displayDevice/devices/onBattery surface. The
// fake display device stands in for the aggregate battery device, which the
// real API does not list in devices, so devices stays empty.
import QtQuick

QtObject {
    // Non-null so BatteryPage evaluates its percentage, state and timeToEmpty bindings.
    readonly property QtObject displayDevice: QtObject {
        readonly property string model: "Test battery"
        readonly property real percentage: 0.55
        readonly property int state: UPowerDeviceState.Charging
        readonly property real timeToEmpty: 3600
        readonly property real timeToFull: 0
        readonly property bool isPresent: true
        readonly property bool ready: true
        readonly property bool isLaptopBattery: true
    }
    readonly property var devices: ({ values: [] })
    readonly property bool onBattery: false
}
