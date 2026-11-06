import QtQuick
import LerpCore

Item {
    id: g

    readonly property bool nativePane: GlassPolicy.nativeLiquid
    readonly property bool solid: GlassPolicy.panelSolid
    property bool dark: true
    property real cornerR: 20
    property real tint: 0.4

    Rectangle {
        anchors.fill: parent
        radius: g.cornerR
        color: g.solid
            ? (g.dark ? "#1b1b1d" : "#f3f3f5")
            : ((g.nativePane || GlassPolicy.mode === "frost")
                ? GlassPolicy.paneColor(g.dark, g.tint)
                : (g.dark
                    ? Qt.rgba(0.12, 0.12, 0.13, 0.30 + g.tint * 0.9)
                    : Qt.rgba(1, 1, 1, 0.30 + g.tint * 0.7)))
        border.width: g.nativePane ? 0 : 1
        border.color: Qt.rgba(1, 1, 1, g.dark ? 0.14 : 0.35)
    }
}
