// Offscreen test stub: the declared IPC methods run locally, no socket exists.
import QtQuick

QtObject {
    id: handler
    property string target: ""
    Component.onCompleted: IpcHandlerRegistry.register(handler)
    Component.onDestruction: IpcHandlerRegistry.unregister(handler)
}
