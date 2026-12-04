import QtQuick
import Quickshell
import Quickshell.Wayland
import LerpCore
import UI
import "dock"

// Separate backdrop layer for the Dock pill and hover tooltip so translucent
// app icons extending above the pill do not collide with compositor liquidKey.
PanelWindow {
    id: gwin

    required property var host
    required property var screenInfo
    required property var dockWin

    screen: screenInfo
    anchors { left: true; right: true; bottom: true }
    implicitHeight: dockWin ? dockWin.dWindowHeight : 1
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.namespace: "lerp-dock"
    WlrLayershell.layer: (OverviewService.open || OverviewService.nativeOpen) ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    mask: Region {
        Region { item: bgChrome.visible ? bgChrome : null }
        Region { item: bgTip.visible ? bgTip : null }
    }

    Item {
        anchors.fill: parent

        DockGlassChrome {
            id: bgChrome
            visible: gwin.dockWin !== null && gwin.dockWin.glassW > 0 && gwin.dockWin.glassH > 0 && gwin.dockWin.glassY < gwin.height
            x: gwin.dockWin ? gwin.dockWin.glassX : 0
            y: gwin.dockWin ? gwin.dockWin.glassY : 0
            width: gwin.dockWin ? gwin.dockWin.glassW : 0
            height: gwin.dockWin ? gwin.dockWin.glassH : 0
            host: gwin.host
            solid: gwin.dockWin ? gwin.dockWin.solid : false
            cornerRadius: gwin.dockWin ? gwin.dockWin.dCornerRadius : 18
            bgHeight: gwin.dockWin ? gwin.dockWin.dBgHeight : 64
            paneColor: GlassPolicy.paneColor(gwin.host.dockDark, gwin.host.glassOpacity)
        }

        DockHoverLabel {
            id: bgTip
            z: 20
            visible: opacity > 0.001
            opacity: (gwin.dockWin && gwin.dockWin.tipShown) ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.fast } }
            host: gwin.host
            cellData: gwin.dockWin ? gwin.dockWin.tipCellData : ({ kind: "sep", name: "" })
            isSep: !cellData || cellData.kind === "sep"
            shadowDark: 0.20
            shadowLight: 0.18
            x: gwin.dockWin ? Math.round(gwin.dockWin.tipAnchorX - width / 2) : 0
            y: gwin.dockWin ? Math.round(gwin.dockWin.tipAnchorY - height - Math.round(9 * gwin.host.labelK)) : 0
        }
    }
}
