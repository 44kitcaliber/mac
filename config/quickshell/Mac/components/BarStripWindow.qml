import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: stripWin
    required property var host
    required property var screenInfo
    required property var pluginHost
    required property var bpal
    required property var panel
    readonly property bool popOpen: panel.pop !== "" && panel.pop !== "spot"

    screen: screenInfo
    anchors { left: true; right: true; top: true }
    implicitHeight: host.barH + host.popRoom
    color: "transparent"
    visible: host.barEnabled

    exclusionMode: ExclusionMode.Normal
    exclusiveZone: host.barEnabled ? host.barH : 0

    WlrLayershell.namespace: "lerp-bar-strip"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    mask: Region { item: stripMask }

    Item {
        id: stripRoot
        anchors.fill: parent

        BarStrip {
            host: stripWin.host
            panel: stripWin.panel
            barPal: stripWin.bpal
            pluginHost: stripWin.pluginHost
            screenInfo: stripWin.screenInfo
            screenBar: stripWin.panel.screenBar
        }

        Item {
            x: 0; y: 0
            width: stripWin.width
            height: stripWin.host.barH
            HoverHandler {
                onHoveredChanged: if (stripWin.panel) stripWin.panel.barStripHovered = hovered
            }
        }

        MouseArea {
            x: 0
            y: stripWin.host.barH
            width: stripWin.width
            height: Math.max(0, stripWin.height - stripWin.host.barH)
            visible: stripWin.popOpen
            acceptedButtons: Qt.AllButtons
            onPressed: stripWin.panel.pop = ""
        }
    }

    Item {
        id: stripMask
        width: stripWin.width
        height: stripWin.popOpen ? stripWin.height : stripWin.host.barH
    }
}
