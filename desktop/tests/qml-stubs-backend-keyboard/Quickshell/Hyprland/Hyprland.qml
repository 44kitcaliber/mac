pragma Singleton
// Recording fake for the keyboard service: the socket path is an identifier
// and rawEvent is emitted by the smoke, never by a compositor.
import QtQml

QtObject {
    readonly property string requestSocketPath: "/tmp/lerp-test-hyprland.sock"
    signal rawEvent(var event)

    function emit(name, data) {
        rawEvent({ name: String(name), data: data === undefined ? "" : String(data) });
    }
}
