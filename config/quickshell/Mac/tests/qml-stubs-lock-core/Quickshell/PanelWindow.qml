import QtQuick
import "../testlib/Registry.js" as Reg

Item {
    id: win
    property var screen: null
    property int exclusionMode: 0
    property color color: "transparent"
    property string wlrNamespace: ""
    property int wlrLayer: 0
    property int wlrKeyboardFocus: 0

    Component.onCompleted: Reg.windows.push(win)
}
