pragma Singleton
import QtQuick

QtObject {
    readonly property QtObject devices: QtObject { property var values: [] }
    property bool wifiEnabled: false
    readonly property bool wifiHardwareEnabled: true
    readonly property int backend: NetworkBackendType.None
    readonly property var connectivity: 0
}
