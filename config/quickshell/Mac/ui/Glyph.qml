import QtQuick

Rectangle {
    id: gl
    property string kind: ""
    property string fam: Theme.fontFamily
    property string wg: ""
    property color c1: Theme.glyph.c1
    property color c2: Theme.glyph.c2
    property string tileStyle: Theme.iconStyle    // "default" | "dark" | "clear" | "tinted"
    readonly property bool darkTile: gl.tileStyle === "dark"
    readonly property bool clearTile: gl.tileStyle === "clear"
    readonly property bool tintedTile: gl.tileStyle === "tinted"
    readonly property color ink: gl.clearTile
        ? (Theme.iconStyleDark ? Qt.rgba(1, 1, 1, 0.88) : Qt.rgba(0.14, 0.14, 0.18, 0.82))
        : gl.tintedTile
        ? Qt.rgba(Math.min(1, Theme.accent.r * 0.32 + 0.68), Math.min(1, Theme.accent.g * 0.32 + 0.68), Math.min(1, Theme.accent.b * 0.32 + 0.68), 0.96)
        : !gl.darkTile ? Theme.colors.selectedText
        : (0.2126 * gl.c1.r + 0.7152 * gl.c1.g + 0.0722 * gl.c1.b) > 0.3 ? gl.c1
        : (0.2126 * gl.c2.r + 0.7152 * gl.c2.g + 0.0722 * gl.c2.b) > 0.3 ? gl.c2 : Theme.tileDark.ink
    Accessible.ignored: true
    readonly property real artScale: Math.min(width, height) / 24
    width: 24; height: 24; radius: 6 * gl.artScale
    gradient: Gradient {
        GradientStop {
            position: 0.0
            color: gl.darkTile ? Theme.tileDark.top
                 : gl.clearTile ? (Theme.iconStyleDark ? Qt.rgba(0.54, 0.55, 0.58, 0.62) : Qt.rgba(0.76, 0.77, 0.80, 0.72))
                 : gl.tintedTile ? Qt.rgba(Math.min(1, Theme.accent.r * 0.88 + 0.12), Math.min(1, Theme.accent.g * 0.88 + 0.12), Math.min(1, Theme.accent.b * 0.88 + 0.12), 1)
                 : gl.c1
        }
        GradientStop {
            position: 1.0
            color: gl.darkTile ? Theme.tileDark.bottom
                 : gl.clearTile ? (Theme.iconStyleDark ? Qt.rgba(0.36, 0.37, 0.40, 0.70) : Qt.rgba(0.60, 0.61, 0.65, 0.78))
                 : gl.tintedTile ? Qt.rgba(Theme.accent.r * 0.76, Theme.accent.g * 0.76, Theme.accent.b * 0.76, 1)
                 : gl.c2
        }
    }
    border.width: 1
    border.color: gl.clearTile ? Qt.rgba(1, 1, 1, 0.28)
                : gl.darkTile ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(0, 0, 0, 0.14)

    // 20/24 fill on dark tiles, 17/24 on coloured tiles.
    readonly property string symbol: gl.wg !== "" ? gl.wg : gl.kind
    WGlyph {
        visible: gl.symbol !== ""
        anchors.centerIn: parent
        width: (gl.darkTile ? 20 : 17) * gl.artScale; height: width
        kind: gl.symbol
        color: gl.ink
        level: gl.symbol === "battery" ? 100 : 3
    }
}
