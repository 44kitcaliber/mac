import QtQuick
import "../../testlib/Registry.js" as Reg

Item {
    id: lock
    property bool locked: false
    property bool secure: false

    Component.onCompleted: Reg.session = lock
}
