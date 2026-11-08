pragma Singleton
// Recording hardware audio calls made through the MenuService IPC target.
import QtQml

QtObject {
    property var calls: []

    function record(name, amount) {
        var next = calls.slice();
        next.push(amount === undefined ? [name] : [name, amount]);
        calls = next;
    }

    function hwVolume(delta) { record("volume", delta); }
    function hwMute() { record("mute"); }
    function hwMicMute() { record("micMute"); }
}
