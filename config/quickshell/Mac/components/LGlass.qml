import QtQuick
import LerpCore
import LerpSystem

Item {
    id: g

    readonly property bool nativePane: GlassPolicy.nativeLiquid
    readonly property bool solid: GlassPolicy.panelSolid
    property bool dark: true
    property real cornerR: 20
    property real tint: 0.4
    property bool analytical: true
    readonly property bool useAnalytical: g.analytical && bd.available && !g.solid && GlassPolicy.nativeMaterial
    // The compositor already tints analytical glass by the Tint slider; only a stronger tint draws.
    readonly property color topUpColor: {
        var a = GlassPolicy.tintTopUp(g.tint);
        if (a <= 0) return "transparent";
        var c = (/^#[0-9a-fA-F]{6}$/.test(GlassPolicy.tintColor) && !GlassPolicy.neutralTint)
            ? Qt.color(GlassPolicy.tintColor) : Qt.color(g.dark ? "#17171a" : "#f7f7f9");
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    BackdropShape {
        id: bd
        anchors.fill: parent
        radius: g.cornerR
        active: g.analytical && !g.solid && GlassPolicy.nativeMaterial
    }

    Rectangle {
        anchors.fill: parent
        radius: g.cornerR
        color: g.solid
            ? (g.dark ? "#1b1b1d" : "#f3f3f5")
            : (g.useAnalytical
                ? g.topUpColor
                : ((g.nativePane || GlassPolicy.mode === "frost")
                    ? GlassPolicy.paneColor(g.dark, g.tint)
                    : (g.dark
                        ? Qt.rgba(0.12, 0.12, 0.13, 0.30 + g.tint * 0.9)
                        : Qt.rgba(1, 1, 1, 0.30 + g.tint * 0.7))))
        border.width: g.nativePane ? 0 : 1
        border.color: Qt.rgba(1, 1, 1, g.dark ? 0.14 : 0.35)
    }
}
