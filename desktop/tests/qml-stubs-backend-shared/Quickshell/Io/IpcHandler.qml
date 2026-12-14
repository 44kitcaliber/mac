// Fake Quickshell IpcHandler. It records its target and registers itself so a
// smoke can call the methods the service declared on this object.
import QtQml

QtObject {
    id: handler
    property string target: ""

    Component.onCompleted: IpcRegistry.add(handler)
    Component.onDestruction: IpcRegistry.remove(handler)
}
