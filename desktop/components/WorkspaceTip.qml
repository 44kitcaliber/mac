// Non-interactive hover label for menu-bar workspace dots (sits outside the strip's input mask).
import QtQuick
import Quickshell.Hyprland
import UI
import Lerp.Core

Item {
    id: tip
    required property var barPal
    property real anchorX: 0
    property real labelY: 0
    property int pendingId: -1
    property int wsId: -1
    property bool shown: false
    readonly property bool ownerVisible: parent ? parent.visible : true

    readonly property string text: {
        var id = tip.wsId;
        if (id < 0) return "";
        var vals = Hyprland.workspaces.values, name = "";
        for (var i = 0; i < vals.length; i++) if (vals[i].id === id) { name = vals[i].name || ""; break; }
        return (name !== "" && name !== String(id)) ? I18n.tr("Workspace ") + id : String(id);
    }

    function hoverAt(id, x) {
        tip.anchorX = x;
        tip.pendingId = id;
        if (tip.shown) tip.wsId = id;
    }
    function clear() {
        tip.pendingId = -1;
        tip.shown = false;
    }
    onOwnerVisibleChanged: if (!ownerVisible) clear()

    Timer {
        id: delay
        interval: 250
        running: tip.pendingId >= 0 && !tip.shown
        onTriggered: { tip.wsId = tip.pendingId; tip.shown = true; }
    }

    width: bubble.width
    height: bubble.height
    y: tip.labelY
    x: Math.max(4, Math.min(tip.anchorX - width / 2, (parent ? parent.width : width) - width - 4))

    Rectangle {
        id: bubble
        width: label.implicitWidth + 16
        height: 22
        radius: 7
        color: tip.barPal.dark ? Qt.rgba(0.16, 0.16, 0.18, 0.94) : Qt.rgba(0.98, 0.98, 0.99, 0.96)
        border.width: 1
        border.color: tip.barPal.sep
        opacity: tip.shown && tip.text !== "" ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }

        Text {
            id: label
            anchors.centerIn: parent
            text: tip.text
            color: tip.barPal.fg
            font.family: tip.barPal.fam
            font.pixelSize: Theme.type.footnote
        }
    }
}
