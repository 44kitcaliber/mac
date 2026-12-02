import QtQuick
import Quickshell
import Quickshell.Wayland
import LerpCore

PanelWindow {
    id: stripWin
    required property var host
    required property var screenInfo
    required property var pluginHost
    required property var bpal
    required property var panel

    screen: screenInfo
    anchors { left: true; right: true; top: true }
    implicitHeight: host.barH
    color: "transparent"
    visible: host.barEnabled

    exclusionMode: ExclusionMode.Normal
    exclusiveZone: host.barEnabled ? host.barH : 0

    WlrLayershell.namespace: "lerp-bar-strip"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    mask: Region { item: stripMask }

    IdleInhibitor { window: stripWin; enabled: DesktopToolsService.keepAwake }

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
    }

    Item {
        id: stripMask
        width: stripWin.width
        height: stripWin.host.barH
    }
}
