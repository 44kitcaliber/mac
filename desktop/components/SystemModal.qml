// Shared fullscreen modal overlay shell for Lerp system dialogs.
// Targets the focused Hyprland monitor with the same clean sheet chrome as PolkitApp.
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import UI
import Lerp.Core

Scope {
    id: root

    property bool open: false
    property real modalWidth: 440
    property real modalMaxHeight: 620
    property real contentHeight: 0
    property bool dismissible: true
    property bool acceptOnEnter: true
    property string layerNamespace: "lerp-dialog"
    property string accessibleName: "Dialog"
    // Liquid Glass / Frost card per GlassPolicy; the solid sheet stays for "none" and fallbacks.
    property bool glass: true
    readonly property bool glassCard: root.glass && !GlassPolicy.panelSolid
    default property alias content: body.data

    signal dismissed()
    signal accepted()

    function shake() {
        if (!Theme.reduceMotion) shakeAnim.restart();
    }

    function focusContent() {
        keyCatcher.forceActiveFocus();
    }

    function computeVisibleHeight() {
        if (root.contentHeight > 0) return root.contentHeight;
        var h = 0;
        for (var i = 0; i < body.children.length; i++) {
            var ch = body.children[i];
            if (ch && ch.visible) {
                var chH = ch.implicitHeight > 0 ? ch.implicitHeight : ch.height;
                if (chH > h) h = chH;
            }
        }
        return h;
    }

    SequentialAnimation {
        id: shakeAnim
        NumberAnimation { target: card; property: "shakeOffset"; to: -10; duration: Theme.fast; easing.type: Easing.InOutQuad }
        NumberAnimation { target: card; property: "shakeOffset"; to: 9; duration: Theme.fast; easing.type: Easing.InOutQuad }
        NumberAnimation { target: card; property: "shakeOffset"; to: -6; duration: Theme.fast; easing.type: Easing.InOutQuad }
        NumberAnimation { target: card; property: "shakeOffset"; to: 4; duration: Theme.fast; easing.type: Easing.InOutQuad }
        NumberAnimation { target: card; property: "shakeOffset"; to: 0; duration: Theme.fast; easing.type: Easing.OutQuad }
    }

    property string latchedScreenName: ""
    function pickScreenName() {
        var focused = Hyprland.focusedMonitor;
        if (focused && focused.name) {
            var all = Quickshell.screens;
            for (var i = 0; i < all.length; i++) {
                if (all[i] && all[i].name === focused.name) return all[i].name;
            }
        }
        return (Quickshell.screens.length > 0 && Quickshell.screens[0]) ? Quickshell.screens[0].name : "";
    }
    Component.onCompleted: if (open) latchedScreenName = pickScreenName()
    onOpenChanged: {
        if (open) latchedScreenName = pickScreenName();
        else if (!overlay.visible) latchedScreenName = "";
    }

    PanelWindow {
        id: overlay

        visible: root.open || dimBackdrop.opacity > 0.01 || card.opacity > 0.01
        onVisibleChanged: if (!visible && !root.open) root.latchedScreenName = ""
        screen: {
            var all = Quickshell.screens;
            if (root.latchedScreenName !== "") {
                for (var i = 0; i < all.length; i++) {
                    if (all[i] && all[i].name === root.latchedScreenName) return all[i];
                }
            }
            return all.length > 0 ? all[0] : null;
        }

        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"

        WlrLayershell.namespace: root.layerNamespace
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        FocusScope {
            id: keyCatcher
            anchors.fill: parent
            focus: root.open

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape && root.dismissible) {
                    root.dismissed();
                    event.accepted = true;
                } else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && root.acceptOnEnter) {
                    root.accepted();
                    event.accepted = true;
                }
            }

            Item {
                id: dimBackdrop
                anchors.fill: parent
                opacity: root.open ? (Theme.dark ? 0.35 : 0.20) : 0
                Behavior on opacity { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
                // The dim leaves a hole under a glass card, or it would grey the glass itself.
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: -1
                        fillColor: "black"
                        fillRule: ShapePath.OddEvenFill
                        PathRectangle { x: 0; y: 0; width: dimBackdrop.width; height: dimBackdrop.height }
                        PathRectangle {
                            x: root.glassCard ? card.x : 0
                            y: root.glassCard ? card.y : 0
                            width: root.glassCard ? card.width : 0
                            height: root.glassCard ? card.height : 0
                            radius: card.radius
                        }
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: if (root.dismissible) root.dismissed()
                }
            }

            RectangularShadow {
                anchors.fill: card
                radius: card.radius
                offset.y: 10
                blur: 32
                // Glass shows the shadow's interior through the card, so it stays lighter there.
                color: Qt.rgba(0, 0, 0, root.glassCard ? (Theme.dark ? 0.30 : 0.14) : (Theme.dark ? 0.50 : 0.22))
                opacity: card.opacity
                scale: card.scale
                cached: false
            }

            Rectangle {
                id: card
                property real shakeOffset: 0
                readonly property real targetHeight: root.contentHeight > 0
                    ? root.contentHeight
                    : root.computeVisibleHeight()

                anchors.centerIn: parent
                anchors.horizontalCenterOffset: shakeOffset
                width: Math.min(root.modalWidth, Math.max(280, overlay.width - 48))
                height: Math.max(80, Math.min(root.modalMaxHeight, Math.min(overlay.height - 72, targetHeight)))
                radius: Theme.radius.xl
                color: root.glassCard ? "transparent" : Theme.colors.sheet
                border.width: root.glassCard ? 0 : 1
                border.color: Theme.colors.sep
                opacity: root.open ? 1 : 0
                scale: root.open ? 1.0 : (Theme.reduceMotion ? 1.0 : 0.94)
                clip: true

                Accessible.role: Accessible.Dialog
                Accessible.name: root.accessibleName

                Behavior on opacity { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }

                LGlass {
                    anchors.fill: parent
                    visible: root.glassCard
                    dark: Theme.dark
                    cornerR: card.radius
                    // Dialogs carry body text and buttons: keep at least the app-menu tint.
                    tint: Math.max(GlassPolicy.opacity, 0.55)
                }
                // Dark body text needs a light floor whatever the backdrop; the compositor tint alone can stay dark.
                Rectangle {
                    anchors.fill: parent
                    visible: root.glassCard && !Theme.dark
                    radius: card.radius
                    color: Qt.rgba(1, 1, 1, 0.55)
                }

                MouseArea { anchors.fill: parent }

                Item {
                    id: body
                    anchors.fill: parent
                }
            }
        }
    }
}
