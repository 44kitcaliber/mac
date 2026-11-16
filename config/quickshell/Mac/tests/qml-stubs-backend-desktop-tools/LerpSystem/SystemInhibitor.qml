// Fake SystemInhibitor: `active` follows the service's binding and `error` is
// settable from the smoke to drive the failure path.
import QtQml

QtObject {
    id: inhibitor
    property bool active: false
    property string error: ""

    Component.onCompleted: SystemInhibitorLog.register(inhibitor)
    Component.onDestruction: SystemInhibitorLog.unregister(inhibitor)
}
