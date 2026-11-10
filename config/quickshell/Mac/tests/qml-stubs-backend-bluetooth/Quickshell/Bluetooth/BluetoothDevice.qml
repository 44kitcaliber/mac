// Fake BlueZ device. Properties are deliberately writable and `var` so the
// smoke can drive every watched signal and check strict boolean handling.
// Action methods only record calls; the test plays the asynchronous BlueZ
// side by changing properties afterwards.
import QtQuick

QtObject {
    property string address: ""
    property string name: ""
    property string deviceName: ""
    property var connected: false
    property var paired: false
    property var bonded: false
    property var trusted: false
    property var pairing: false
    property var batteryAvailable: false
    property real battery: 0
    property int state: 0
    property var adapter: null

    property var calls: []

    function connect() { calls.push("connect"); }
    function disconnect() { calls.push("disconnect"); }
    function pair() { calls.push("pair"); }
    function forget() { calls.push("forget"); }
    function clearCalls() { calls = []; }
}
