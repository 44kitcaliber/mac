import QtQuick
import UI
import Lerp.Core

Item {
    id: base

    property bool open: false
    property bool dark: true
    property string fam: "Open Runde"
    property real k: 1

    readonly property color fg: dark ? Qt.rgba(1, 1, 1, 0.92) : Qt.rgba(0, 0, 0, 0.86)
    readonly property color fg2: dark ? Qt.rgba(1, 1, 1, 0.56) : Qt.rgba(0, 0, 0, 0.52)

    default property alias content: body.data

    function tintColor(da, la) { return dark ? Qt.rgba(1, 1, 1, da) : Qt.rgba(0, 0, 0, la); }

    property real prog: open ? 1 : 0
    Behavior on prog {
        NumberAnimation {
            duration: Settings.bar && Settings.bar.reduceMotion === true ? 0 : (base.open ? Theme.base : Theme.fast)
            easing.type: Easing.OutCubic
        }
    }
    visible: open || prog > 0.01
    opacity: prog

    DockGlassPanel {
        id: panel
        frosted: true
        dark: base.dark
        k: base.k
        radius: 16 * base.k
        tailW: 0; tailH: 0; tailTipR: 0
        width: base.width
        bodyH: base.height
    }

    MouseArea { anchors.fill: parent }

    Item {
        id: body
        anchors.fill: parent
    }
}
