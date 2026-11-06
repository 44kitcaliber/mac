import QtQuick

Item {
    id: root

    required property var host
    property alias ctx: sharedCtx

    width: 0
    height: 0

    GlassCtx {
        id: sharedCtx
        dark: root.host.effDark
        tint: root.host.glassOpacity
        borderTint: root.host.menuBorderColor
        whiteEdge: false
    }
}
