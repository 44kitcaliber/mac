// Fake Wi-Fi access point/network. connected and known are var on purpose so
// the strict === true projections can be exercised.
import QtQuick

QtObject {
    id: net
    property string name: ""
    property var connected: false
    property var known: false
    property var security: undefined
    property real signalStrength: 0.5
    property int state: 0
    property int connectCalls: 0
    property int pskCalls: 0
    property int disconnectCalls: 0
    property string lastPsk: ""
    signal connectionFailed(int reason)

    function connect() {
        connectCalls++;
        FakeNetworkLog.add(["connect", name]);
    }
    function connectWithPsk(password) {
        pskCalls++;
        lastPsk = String(password);
        FakeNetworkLog.add(["psk", name, String(password)]);
    }
    function disconnect() {
        disconnectCalls++;
        FakeNetworkLog.add(["disconnect", name]);
    }
}
