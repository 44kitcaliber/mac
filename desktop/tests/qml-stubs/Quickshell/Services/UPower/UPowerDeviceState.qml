pragma Singleton
// Test stub for Quickshell.Services.UPower.UPowerDeviceState.
//
// Mirrors the real singleton's single ordered enum. QML exposes each member
// directly, so `UPowerDeviceState.Charging` is the int 1 that the comparison
// sites (`dev.state === UPowerDeviceState.Charging`) expect.
import QtQuick

QtObject {
    enum State { Unknown, Charging, Discharging, Empty, FullyCharged, PendingCharge, PendingDischarge }
}
