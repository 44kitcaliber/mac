import QtQuick
import QtQuick.Shapes
import UI
import LerpCore
import LerpSystem

Item {
    id: chrome
    required property var host
    required property bool solid
    required property int cornerRadius
    required property int bgHeight
    required property color paneColor
    readonly property bool useAnalytical: bd.available && !chrome.solid && GlassPolicy.nativeMaterial
        && (chrome.host.frostActive || chrome.host.nativeActive)

    // Tahoe Dock glass, values from WacOS: a 39% grey (0.28 dark, 0.56 light) over a 1.8x
    // saturated blur (1.65 in Frost), 25% more opaque with Tinted icons, a 5% white veil and
    // 2.5% noise. The default Tint (0.42) maps to WacOS's neutral tint slider (0.5).
    readonly property bool dark: chrome.host.dockDark
    readonly property bool frost: GlassPolicy.mode === "frost"
    readonly property real tintK: Math.max(0, Math.min(1, GlassPolicy.opacity / 0.84))
    readonly property real dockTint: {
        var a = 0.39, k = chrome.tintK;
        a = k < 0.5 ? a * 2 * k : a + (1 - a) * (k - 0.5) * 1.4;
        if (Theme.iconStyle === "tinted") a += (1 - a) * 0.25;
        return Math.max(0, Math.min(1, a));
    }
    readonly property color dockTintColor: (/^#[0-9a-fA-F]{6}$/.test(GlassPolicy.tintColor) && !GlassPolicy.neutralTint)
        ? Qt.color(GlassPolicy.tintColor)
        : (chrome.dark ? Qt.rgba(0.28, 0.28, 0.29, 1) : Qt.rgba(0.56, 0.56, 0.57, 1))
    // WacOS lens band: 0.25 x height, 4..20 px; the compositor scales bezels by min(h/180, 1) with a 0.45 floor.
    readonly property real dockBezel: Math.max(4, Math.min(20, 0.25 * chrome.bgHeight)) / Math.max(0.45, Math.min(1, chrome.bgHeight / 180))

    BackdropShape {
        id: bd
        anchors.fill: parent
        radius: chrome.cornerRadius
        active: !chrome.solid && GlassPolicy.nativeMaterial && (chrome.host.frostActive || chrome.host.nativeActive)
        tint: chrome.dockTint
        tintColor: chrome.dockTintColor
        saturation: chrome.frost ? 1.65 : 1.8
        grain: 0.0125
        bezel: chrome.dockBezel
    }

    Rectangle {
        visible: chrome.host.frostActive || chrome.host.nativeActive
        anchors.fill: parent
        radius: chrome.cornerRadius
        color: chrome.useAnalytical ? "transparent" : chrome.paneColor
        border.width: 0
        // WacOS's white veil, fading out as the Tint slider nears zero.
        Rectangle {
            visible: chrome.useAnalytical
            anchors.fill: parent
            radius: parent.radius
            color: Qt.rgba(1, 1, 1, 0.05 * Math.min(1, 2 * chrome.tintK))
            border.width: 0
        }
        // Light-mode Dock keeps a subtle dark veil in Clear style so white glyphs stay readable.
        Rectangle {
            visible: chrome.host.nativeActive && !chrome.host.dockDark && Theme.iconStyle === "clear"
            anchors.fill: parent
            radius: parent.radius
            color: Qt.rgba(8 / 255, 16 / 255, 28 / 255, 0.24)
            border.width: 0
        }
        Rectangle {
            visible: !chrome.host.nativeActive
            anchors.fill: parent
            radius: parent.radius - 0.35
            color: "transparent"
            border.width: 0.25
            border.color: chrome.host.dockDark ? Qt.rgba(1, 1, 1, 0.06) : Qt.rgba(1, 1, 1, 0.12)
        }
    }

    Rectangle {
        visible: !chrome.host.frostActive && !chrome.host.nativeActive
        anchors.fill: parent
        radius: chrome.cornerRadius
        color: chrome.solid
               ? (chrome.host.dockDark ? "#1b1b1d" : "#f3f3f5")
               : (chrome.host.dockDark ? Qt.rgba(0.10, 0.10, 0.11, chrome.host.glassOpacity)
                                       : Qt.rgba(1, 1, 1, chrome.host.glassOpacity * 0.55))
        border.width: 0

        Rectangle {
            anchors.fill: parent
            anchors.margins: 0
            radius: parent.radius - 0.35
            color: "transparent"
            border.width: 0.25
            border.color: chrome.host.dockDark ? Qt.rgba(1, 1, 1, 0.06) : Qt.rgba(1, 1, 1, 0.12)
        }
    }

    // WacOS rim on analytical glass: a thin dark outline under a vertical light gradient,
    // brighter at the top and bottom (refracting glass dims both to 30% of the Frost values).
    Shape {
        id: rim
        visible: chrome.useAnalytical
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        readonly property real r: Math.max(0, Math.min(chrome.cornerRadius, Math.min(width, height) / 2))
        readonly property real spec: chrome.frost ? 1 : 0.3
        readonly property real hi: (chrome.dark ? 0.24 : 0.42) * spec
        readonly property real lo: (chrome.dark ? 0.06 : 0.12) * spec
        ShapePath {
            strokeColor: Qt.rgba(0, 0, 0, chrome.frost ? (chrome.dark ? 0.38 : 0.10) : (chrome.dark ? 0.18 : 0.03))
            strokeWidth: 1
            fillColor: "transparent"
            PathRectangle { x: 0.5; y: 0.5; width: Math.max(0, chrome.width - 1); height: Math.max(0, chrome.height - 1); radius: Math.max(0, rim.r - 0.5) }
        }
        ShapePath {
            strokeWidth: -1
            fillRule: ShapePath.OddEvenFill
            fillGradient: LinearGradient {
                x1: 0; y1: 0; x2: 0; y2: chrome.height
                GradientStop { position: 0.00; color: Qt.rgba(1, 1, 1, rim.hi) }
                GradientStop { position: 0.35; color: Qt.rgba(1, 1, 1, rim.lo) }
                GradientStop { position: 0.65; color: Qt.rgba(1, 1, 1, rim.lo) }
                GradientStop { position: 1.00; color: Qt.rgba(1, 1, 1, rim.hi * 0.75) }
            }
            PathRectangle { x: 0; y: 0; width: chrome.width; height: chrome.height; radius: rim.r }
            PathRectangle { x: 1; y: 1; width: Math.max(0, chrome.width - 2); height: Math.max(0, chrome.height - 2); radius: Math.max(0, rim.r - 1) }
        }
    }

    MenuBorder {
        visible: !chrome.useAnalytical
        anchors.fill: parent
        cornerR: chrome.cornerRadius
        dark: chrome.host.dockDark
        tint: chrome.host.bar ? chrome.host.bar.menuBorderColor : "#8A9AB5"
        outline: false
    }

    // Two mirrored end caps paint the fading side hairline once instead of repainting a full-width Canvas on magnification.
    Repeater {
        model: chrome.host.nativeActive ? 0 : 2
        delegate: Canvas {
            id: cap
            required property int index
            readonly property real fadeW: Math.min(chrome.cornerRadius, chrome.bgHeight / 2) * 1.05
            anchors.top: parent.top;       anchors.topMargin: -3
            anchors.bottom: parent.bottom; anchors.bottomMargin: -3
            width: Math.ceil(3 + fadeW) + 3
            antialiasing: true
            x: index === 0 ? -3 : parent.width + 3 - width
            transform: Scale { origin.x: cap.width / 2; xScale: cap.index === 0 ? 1 : -1 }
            readonly property real strength: chrome.host.dockDark ? 0.14 : 0.12
            onStrengthChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            Connections { target: chrome.host; function onCornerRadiusChanged() { cap.requestPaint(); } }
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                var m = 3, H = height;
                var h = H - 2 * m;
                if (h < 4) return;
                var r = Math.max(2, Math.min(chrome.cornerRadius, h / 2));
                var fade = r * 1.05;
                var w = 2 * (fade + r) + 8;
                var g = ctx.createLinearGradient(m, 0, m + w, 0);
                var N = 24;
                for (var k = 0; k <= N; k++) {
                    var u = k / N, sm = u * u * u * (u * (u * 6 - 15) + 10), al = (strength * (1 - sm)).toFixed(4);
                    g.addColorStop(u * fade / w, "rgba(0,0,0," + al + ")");
                    g.addColorStop(1 - u * fade / w, "rgba(0,0,0," + al + ")");
                }
                ctx.strokeStyle = g;
                ctx.lineWidth = 1.6;
                ctx.beginPath();
                ctx.moveTo(m + r, m);
                ctx.lineTo(m + w - r, m);
                ctx.arc(m + w - r, m + r, r, 1.5 * Math.PI, 2 * Math.PI, false);
                ctx.lineTo(m + w, m + h - r);
                ctx.arc(m + w - r, m + h - r, r, 0, 0.5 * Math.PI, false);
                ctx.lineTo(m + r, m + h);
                ctx.arc(m + r, m + h - r, r, 0.5 * Math.PI, Math.PI, false);
                ctx.lineTo(m, m + r);
                ctx.arc(m + r, m + r, r, Math.PI, 1.5 * Math.PI, false);
                ctx.closePath();
                ctx.stroke();
            }
        }
    }

    Loader {
        anchors.fill: parent
        active: !chrome.host.nativeActive && !chrome.host.frostActive
        sourceComponent: CornerBorder {
            anchors.fill: parent
            cornerR: chrome.cornerRadius
            dark: chrome.host.dockDark
            tint: chrome.host.bar ? chrome.host.bar.menuBorderColor : "#8A9AB5"
            amount: 0.12
            lineW: 0.35
            fade: false
        }
    }
}
