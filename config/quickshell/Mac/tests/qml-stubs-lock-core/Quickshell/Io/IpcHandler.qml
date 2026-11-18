import QtQml
import "../../testlib/Registry.js" as Reg

QtObject {
    id: handler
    property string target: ""
    property bool enabled: true

    Component.onCompleted: Reg.ipc = handler
}
