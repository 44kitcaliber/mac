import QtQuick

// A tray icon in one ink colour, after WacOS's menu-bar filter for original (colour) icons, like
// macOS template images. Every pixel takes the ink colour; when the icon has luminance detail
// (a spread over 0.25), its luminance moves into alpha (dark bar: 0.30 + 0.70 t; light bar:
// 1 - 0.70 t), so inner shapes survive as transparency. Alpha is scaled by 0.96 (dark) / 0.88
// (light). A hidden Canvas measures the luminance range; traymono.frag draws the icon.
Item {
    id: mono

    property url source
    property color ink: "white"
    property bool dark: true
    property real lmin: 0
    property real lmax: 0

    width: 16
    height: 16

    Image {
        id: img
        anchors.fill: parent
        visible: false
        source: mono.source
        sourceSize: Qt.size(32, 32)
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
        cache: String(mono.source).indexOf("image://qsimage/") !== 0
    }

    ShaderEffect {
        anchors.fill: parent
        visible: img.status === Image.Ready
        property variant source: img
        property color ink: mono.ink
        property real darkBar: mono.dark ? 1 : 0
        property real lmin: mono.lmin
        property real lmax: mono.lmax
        fragmentShader: Qt.resolvedUrl("../traymono.frag.qsb")
    }

    // Luminance range of the opaque pixels (alpha >= 0.5), as WacOS measures it.
    Canvas {
        id: probe
        width: 32
        height: 32
        opacity: 0
        property url _loaded: ""
        function reload() {
            if (String(_loaded) !== "" && String(_loaded) !== String(mono.source)) unloadImage(_loaded);
            _loaded = mono.source;
            if (String(mono.source) === "") return;
            if (isImageLoaded(mono.source)) requestPaint();
            else loadImage(mono.source);
        }
        Component.onCompleted: reload()
        Connections {
            target: mono
            function onSourceChanged() { probe.reload(); }
        }
        onImageLoaded: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            if (String(mono.source) === "" || !isImageLoaded(mono.source)) return;
            ctx.drawImage(mono.source, 0, 0, 32, 32);
            const d = ctx.getImageData(0, 0, 32, 32).data;
            let lo = 1, hi = 0;
            for (let i = 0; i < d.length; i += 4) {
                if (d[i + 3] < 128) continue;
                const l = (0.2126 * d[i] + 0.7152 * d[i + 1] + 0.0722 * d[i + 2]) / 255;
                if (l < lo) lo = l;
                if (l > hi) hi = l;
            }
            mono.lmin = lo;
            mono.lmax = hi;
        }
    }
}
