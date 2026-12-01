pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: root

    property var src: null
    property size srcSize: Qt.size(1, 1)
    property point origin: Qt.point(0, 0)
    property color baseColor: "#2B2B2D"
    property bool glass: true
    readonly property bool solid: !Theme.glassEnabled
    property bool flat: Theme.glassStyle === "frost"
    property bool blurOn: Theme.glassBlur !== false
    property real flatBlurPx: Theme.glassBlurPx
    property url shaderUrl: ""
    property bool dark: true
    property real cornerR: height / 2
    property real bezelRatio: 0.48
    property real depth: Theme.glassDepth
    property real dispersion: Theme.glassDispersion
    property real thickness: 16
    property real strengthMul: 1.0
    property real liquid: 1.0
    property real rim: 0.1125
    property real splay: Theme.glassSplay
    property real grain: 0.03
    property real tint: 0.42
    property real tintMul: 1.0
    property real shadowAmt: 0
    property real blurPx: Theme.glassBlurPx

    readonly property bool own: src === null || src === undefined
    readonly property color frosted: Qt.rgba(baseColor.r, baseColor.g, baseColor.b, Math.min(1, Math.max(0, 0.4 + tint * 0.6)))

    signal failed()

    // Pad own backdrop so edge refraction/blur never samples outside the source bounds.
    Item {
        id: ownBackdrop
        visible: root.own && root.glass
        x: -40
        y: -40
        width: Math.max(1, root.width + 80)
        height: Math.max(1, root.height + 80)

        Rectangle {
            anchors.fill: parent
            color: root.baseColor
        }
    }

    ShaderEffectSource {
        id: ownSrc
        visible: false
        sourceItem: (root.own && root.glass) ? ownBackdrop : null
        hideSource: true
        live: true
        mipmap: true
    }

    Rectangle {
        anchors.fill: parent
        visible: !root.glass || !shaderLoader.active
        radius: root.cornerR
        color: root.solid ? root.baseColor : root.frosted
    }

    Loader {
        id: shaderLoader
        anchors.fill: parent
        active: root.glass && root.shaderUrl.toString() !== ""
        visible: active

        sourceComponent: Item {
            ShaderEffect {
                readonly property real pad: 10
                x: -pad
                y: -pad
                width: Math.max(1, root.width) + pad * 2
                height: Math.max(1, root.height) + pad * 2

                readonly property var src: root.own ? ownSrc : root.src
                readonly property size itemSize: Qt.size(width, height)
                readonly property size glassSize: Qt.size(Math.max(1, root.width), Math.max(1, root.height))
                readonly property size srcSize: root.own ? Qt.size(ownBackdrop.width, ownBackdrop.height) : root.srcSize
                // ShaderEffect starts at (-pad, -pad), so subtract pad to align px + srcOffset with root's origin.
                readonly property point srcOffset: root.own
                    ? Qt.point(40 - pad, 40 - pad)
                    : Qt.point(root.origin.x - pad, root.origin.y - pad)
                readonly property real radius: Math.min(root.cornerR, Math.min(root.width, root.height) * 0.5)
                readonly property real bezel: Math.min(Math.max(1, root.depth), Math.min(root.width, root.height) * root.bezelRatio)
                // Keep refraction depth bounded by the slab's minor axis so small controls never fold across their centre.
                readonly property real thickness: root.flat ? 0
                    : Math.min(root.thickness * root.liquid * root.strengthMul * 1.6,
                               Math.min(root.width, root.height) * 0.36)
                readonly property real dispersion: root.flat ? 0 : Math.max(0, Math.min(0.5, root.dispersion)) * root.strengthMul
                readonly property real magnify: root.flat ? 0 : 0.05 * root.liquid * root.strengthMul * 1.6
                readonly property real rim: root.rim
                readonly property real splay: Math.max(0, Math.min(1, root.splay))
                readonly property real grain: root.grain * 0.2
                readonly property real blurPx: !root.blurOn ? 0 : (root.flat ? root.flatBlurPx : root.blurPx)
                readonly property real tintMix: root.tint * 0.55 * root.tintMul
                readonly property real saturation: 1.25
                readonly property real dark: root.dark ? 1 : 0
                readonly property real debug: 0
                readonly property real shadowAmt: root.shadowAmt
                readonly property real flatMode: root.flat ? 1 : 0
                readonly property real rimTint: 1
                readonly property real ringW: 0

                fragmentShader: root.shaderUrl
                onStatusChanged: if (status === ShaderEffect.Error)
                    root.failed()
            }
        }
    }
}
