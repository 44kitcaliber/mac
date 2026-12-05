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

    // Fixed hover mask keeps blur_input_region and the Liquid SDF box stable mid-sweep.
    mask: Region {
        Region { item: bgChrome.visible ? stableMask : null }
    }

    Item {
        id: rootItem
        anchors.fill: parent

        property int settleFrames: 0
        readonly property bool animating: gwin.dockWin !== null && gwin.dockWin.glassAnimating
        readonly property bool maskExpanded: animating || (gwin.dockWin !== null && gwin.dockWin.glassHoverActive) || bgTip.visible || settleFrames > 0

        Item {
            id: stableMask
            readonly property real mw: gwin.dockWin ? (rootItem.maskExpanded ? gwin.dockWin.glassHoverMaskW : gwin.dockWin.glassRestMaskW) : 0
            x: Math.max(0, Math.floor((rootItem.width - mw) / 2))
            width: Math.min(rootItem.width, Math.ceil(mw))
            y: rootItem.maskExpanded
               ? Math.max(0, Math.floor(gwin.dockWin ? gwin.dockWin.glassHoverTop : bgChrome.y))
               : Math.max(0, Math.floor(bgChrome.y))
            height: Math.max(0, rootItem.height - y)
        }

        function nudge() {
            rootItem.settleFrames = 4;
            if (typeof gwin.requestUpdate === "function") gwin.requestUpdate();
        }

        Connections {
            target: gwin.dockWin
            function onGlassWChanged() { rootItem.nudge(); }
            function onGlassYChanged() { rootItem.nudge(); }
        }

        FrameAnimation {
            running: rootItem.animating || rootItem.settleFrames > 0
            onTriggered: {
                if (typeof gwin.requestUpdate === "function") gwin.requestUpdate();
                if (!rootItem.animating && rootItem.settleFrames > 0)
                    rootItem.settleFrames--;
            }
        }

        DockGlassChrome {
            id: bgChrome
            visible: gwin.dockWin !== null && gwin.dockWin.glassW > 0 && gwin.dockWin.glassH > 0 && gwin.dockWin.glassY < gwin.height
            anchors.horizontalCenter: parent.horizontalCenter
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
