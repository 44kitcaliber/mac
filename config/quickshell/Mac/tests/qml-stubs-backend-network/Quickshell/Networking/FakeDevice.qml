// Fake NetworkManager device with a writable network list and scanner flag.
import QtQuick

QtObject {
    id: device
    property int type: DeviceType.None
    property string name: ""
    property var connected: false
    property int state: 0
    property bool scannerEnabled: false
    property FakeNetworkModel networks: FakeNetworkModel { }
    property int disconnectCalls: 0

    function disconnect() {
        disconnectCalls++;
        FakeNetworkLog.add(["device-disconnect", name]);
    }
}
