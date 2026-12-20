import QtQuick
import Lerp.Core
import Lerp.System

Item {
    id: g

    readonly property bool nativePane: GlassPolicy.nativeLiquid
    readonly property bool solid: GlassPolicy.panelSolid
    property bool dark: true
    property real cornerR: 20
    property real tint: 0.4
    property bool analytical: true
    readonly property bool useAnalytical: g.analytical && bd.available && !g.solid && GlassPolicy.nativeMaterial
    // Compositor tint for this shape on analytical glass (-1 keeps the global Tint).
    property real materialTint: -1

    BackdropShape {
        id: bd
        anchors.fill: parent
        radius: g.cornerR
        active: g.analytical && !g.solid && GlassPolicy.nativeMaterial
        tint: g.materialTint
    }

    Rectangle {
        anchors.fill: parent
        radius: g.cornerR
        color: g.solid
            ? (g.dark ? "#1b1b1d" : "#f3f3f5")
            : (g.useAnalytical
                ? "transparent"
                : ((g.nativePane || GlassPolicy.mode === "frost")
                    ? GlassPolicy.paneColor(g.dark, g.tint)
                    : (g.dark
                        ? Qt.rgba(0.12, 0.12, 0.13, 0.30 + g.tint * 0.9)
                        : Qt.rgba(1, 1, 1, 0.30 + g.tint * 0.7))))
        border.width: g.nativePane ? 0 : 1
        border.color: Qt.rgba(1, 1, 1, g.dark ? 0.14 : 0.35)
    }
}
