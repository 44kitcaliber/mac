import QtQuick
import "testlib/Registry.js" as Reg

Item {
    id: ls
    required property var st
    property var appearance: null
    property bool isPrimary: true

    Component.onCompleted: Reg.screens.push(ls)
}
