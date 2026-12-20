import QtQuick
import UI
import Lerp.System
import "../.."
import Lerp.Core as Core
import Lerp.Core.I18n

PageBase {
    id: page
    title: I18n.tr("Appearance")
    description: I18n.tr("Theme, accent colour, glass material and fonts.")
    helpLabel: I18n.tr("Appearance Help")
    footerRight: [
        Button {
            text: I18n.tr("More in Accessibility Settings\u2026")
            onClicked: if (page.ctx) page.ctx.push("a11y-display")
        }
    ]

    readonly property var settings: page.ctx ? page.ctx.settings : null
    // Bind through store objects so QML tracks changes; C++ method calls do not notify.
    readonly property var glassData: settings ? settings.glass : ({})
    readonly property var appearanceData: settings && settings.appearance ? settings.appearance : ({})
    readonly property string iconStyle: appearanceData.iconStyle || "default"
    readonly property bool glassMaster: glassData.enabled !== false
    readonly property string glassMode: settings ? settings.glassMode() : "none"
    readonly property bool glassLiquid: glassMode === "liquid"
    readonly property bool glassBlurOn: glassData.blurEnabled !== false
    readonly property bool blurOn: glassMaster && glassBlurOn
    readonly property bool reduceTransparencyOn: glassData.reduceTransparency === true
    readonly property real glassTintValue: glassNum("opacity", 0.42)
    readonly property real frostMenuTintValue: glassNum("frostMenuTint", 0.58)
    readonly property real glassBlurValue: glassNum("blur", 5)
    readonly property real glassLiquidValue: glassNum("liquid", 1.0)
    readonly property real glassRimValue: glassNum("rim", 0.45)
    readonly property real glassGrainValue: glassNum("grain", 0.015)

    // `dragBlend` keeps preview and slider live during drags before IPC round-trips.
    property real dragBlend: -1
    readonly property real glassSliderPos: dragBlend >= 0 ? dragBlend : Math.max(0, Math.min(1, glassTintValue / 0.78))
    readonly property var liveBlend: dragBlend >= 0 ? blendParams(dragBlend) : null
    readonly property real liveOpacity: liveBlend ? liveBlend.opacity : glassTintValue
    readonly property real liveBlur: liveBlend ? liveBlend.blur : glassBlurValue
    readonly property real liveLiquid: liveBlend ? liveBlend.liquid : glassLiquidValue
    readonly property real liveRim: liveBlend ? liveBlend.rim : glassRimValue
    onGlassDataChanged: dragBlend = -1
    readonly property color previewTint: Theme.dark ? Theme.colors.surfaceHigh : Theme.colors.surface

    function blendParams(k) {
        return {
            opacity: Math.round((k * 0.78) * 100) / 100,
            blur: Math.round(k * 6 + k * k * 14),
            liquid: Math.round((1.50 - k * 1.00) * 100) / 100,
            rim: Math.round((0.80 - k * 0.60) * 100) / 100
        };
    }
    function glassNum(key, fallback) {
        var v = glassData ? glassData[key] : undefined;
        return typeof v === "number" && isFinite(v) ? v : fallback;
    }
    function setGlass(key, value) { if (settings) settings.set("glass", key, value); }
    readonly property var glassPresets: ["lerp", "wacos", "tahoe", "custom"]
    readonly property string glassPreset: Core.GlassStyle.current(glassData)
    function applyGlassPreset(name) {
        var p = Core.GlassStyle.presetPatch(name);
        for (var k in p) page.setGlass(k, p[k]);
    }
    function glassDefault(key) { return Core.GlassStyle.DEFAULTS[key]; }
    function applyGlassBlend(t) {
        var k = Math.max(0, Math.min(1, Number(t)));
        page.dragBlend = k;
        if (settings) settings.patch("glass", blendParams(k));
    }
    function setGlassStyle(style) {
        if (!settings) return;
        settings.patch("glass", { enabled: true, style: style, blurEnabled: true, reduceTransparency: false });
    }
    function setIconStyle(style) {
        if (settings) settings.set("appearance", "iconStyle", style);
    }

    readonly property var accentPalette: {
        var out = [];
        for (var i = 0; i < Theme.accentPalette.length; i++) {
            var p = Theme.accentPalette[i];
            out.push({ name: I18n.tr(p.name), c: p.c });
        }
        return out;
    }
    readonly property var accentSwatches: [
        { name: I18n.tr("Multicolor"), c: "multicolor", multicolor: true }
    ].concat(page.accentPalette)
    readonly property string accentMode: appearanceData.accentMode || "multicolor"
    readonly property string currentAccent: page.ctx ? String(page.ctx.dock.accent).toLowerCase() : String(Theme.accent).toLowerCase()
    readonly property string activeSwatch: page.accentMode === "multicolor" ? "multicolor" : page.currentAccent
    readonly property string highlightColor: appearanceData.highlightColor || "auto"
    readonly property int highlightIndex: {
        if (page.highlightColor === "auto") return 0;
        var lc = page.highlightColor.toLowerCase();
        for (var i = 0; i < page.accentPalette.length; i++) {
            if (page.accentPalette[i].c.toLowerCase() === lc) return i + 1;
        }
        return 0;
    }
    readonly property var highlightModel: {
        var out = [I18n.tr("Automatic")];
        for (var i = 0; i < page.accentPalette.length; i++) out.push(page.accentPalette[i].name);
        return out;
    }
    function selectAccentSwatch(c) {
        if (c === "multicolor") {
            if (settings) settings.set("appearance", "accentMode", "multicolor");
            if (page.ctx && page.accentPalette.length > 0) page.ctx.dock.setLook("accent", page.accentPalette[0].c);
            return;
        }
        if (settings) settings.set("appearance", "accentMode", "custom");
        if (page.ctx) page.ctx.dock.setLook("accent", c);
    }

    property bool scrollBarsAvailable: GSettingsBridge.available
        && GSettingsBridge.hasKey("org.gnome.desktop.interface", "overlay-scrolling")
    property bool overlayScrolling: true
    function refreshOverlayScrolling() {
        page.scrollBarsAvailable = GSettingsBridge.available
            && GSettingsBridge.hasKey("org.gnome.desktop.interface", "overlay-scrolling");
        if (!page.scrollBarsAvailable) return;
        page.overlayScrolling = GSettingsBridge.get("org.gnome.desktop.interface", "overlay-scrolling", true) === true;
    }
    function setOverlayScrolling(on) {
        page.overlayScrolling = on;
        if (!page.scrollBarsAvailable) return;
        GSettingsBridge.set("org.gnome.desktop.interface", "overlay-scrolling", on);
    }
    Component.onCompleted: {
        if (GSettingsBridge.available)
            GSettingsBridge.watchSchema("org.gnome.desktop.interface");
        page.refreshOverlayScrolling();
    }
    Connections {
        target: GSettingsBridge
        function onKeyChanged(schema, key, value) {
            if (schema === "org.gnome.desktop.interface" && key === "overlay-scrolling")
                page.overlayScrolling = value === true;
        }
    }

    Card {
        visible: !!page.ctx && page.ctx.pluginTheme !== ""
        Field {
            title: I18n.tr("Theme plugin active")
            subtitle: I18n.tr("A theme plugin overrides the UI accent, radius and motion. The choices below still set the base look used when no theme is selected (Settings → Plugins → Theme).")
        }
    }

    Card {
        Item {
            width: parent.width
            height: 88

            Label {
                x: Theme.control.inset
                y: 14
                width: 150
                text: I18n.tr("Appearance")
                color: Theme.colors.text
                font.pixelSize: Theme.type.body
                topPadding: 0; leftPadding: 0
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: Theme.control.inset
                y: 12
                spacing: 12
                Repeater {
                    model: [
                        { id: "light", label: I18n.tr("Light"), dark: false, split: false },
                        { id: "dark",  label: I18n.tr("Dark"),  dark: true,  split: false },
                        { id: "auto",  label: I18n.tr("Auto"),  dark: false, split: true }
                    ]
                    delegate: ThemeTile {
                        required property var modelData
                        label: modelData.label
                        dark: modelData.dark
                        split: modelData.split
                        selected: page.ctx && page.ctx.dock.appearanceMode === modelData.id
                        onClicked: if (page.ctx) page.ctx.dock.setAppearance(modelData.id)
                    }
                }
            }
        }

        Item {
            width: parent.width
            height: glassCol.height + 24

            Divider {
                x: Theme.control.inset
                width: parent.width - 2 * Theme.control.inset
            }

            Column {
                id: glassCol
                x: Theme.control.inset
                y: 14
                width: parent.width - 2 * Theme.control.inset
                spacing: 12

                Item {
                    width: parent.width
                    height: lgPreview.height

                    Label {
                        y: 2
                        width: 150
                        text: I18n.tr("Liquid Glass")
                        color: Theme.colors.text
                        font.pixelSize: Theme.type.body
                        topPadding: 0; leftPadding: 0
                    }

                    LiquidGlassPreview {
                        id: lgPreview
                        anchors.right: parent.right
                        width: 256
                        height: 150
                        source: Qt.resolvedUrl("../../../assets/liquid-glass-preview.jpg")
                        tintValue: page.liveOpacity
                        blurValue: page.liveBlur
                        liquidValue: page.liveLiquid
                        rimValue: page.liveRim
                        grainValue: page.glassGrainValue
                        blurOn: page.blurOn
                        flatMode: !page.glassLiquid
                        tintColor: page.previewTint
                        searchLabel: I18n.tr("Search")
                    }
                }

                Item {
                    width: parent.width
                    height: 32

                    Button {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: I18n.tr("Customise Glass\u2026")
                        onClicked: glassSheet.open()
                    }

                    Item {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: 256
                        height: 32
                        opacity: page.blurOn ? 1 : 0.45

                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 2
                            spacing: 8

                            WGlyph {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 16; height: 16
                                kind: "glassClear"
                                color: Theme.colors.text2
                            }
                            Item {
                                width: 208
                                height: 28
                                Slider {
                                    id: glassBlendSlider
                                    width: parent.width
                                    y: 0
                                    enabled: page.blurOn
                                    from: 0; to: 1; stepSize: 0.01
                                    label: I18n.tr("Liquid Glass appearance")
                                    value: page.glassSliderPos
                                    onMoved: v => page.applyGlassBlend(v)
                                }
                                Repeater {
                                    model: [0.06, 0.5, 0.94]
                                    delegate: Rectangle {
                                        required property real modelData
                                        x: Math.round(glassBlendSlider.width * modelData) - 1
                                        y: 23
                                        width: 2; height: 2; radius: 1
                                        color: Theme.colors.text3
                                    }
                                }
                            }
                            WGlyph {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 16; height: 16
                                kind: "glassTinted"
                                color: Theme.colors.text2
                            }
                        }
                    }
                }
            }
        }
    }

    Section {
        title: I18n.tr("Theme")

        Item {
            width: parent.width
            height: 60

            Label {
                x: Theme.control.inset
                y: 12
                width: 120
                text: I18n.tr("Colour")
                color: Theme.colors.text
                font.pixelSize: Theme.type.body
                topPadding: 0; leftPadding: 0
            }

            ColorSwatches {
                anchors.right: parent.right
                anchors.rightMargin: Theme.control.inset
                y: 9
                colors: page.accentSwatches
                current: page.activeSwatch
                style: "ring"
                showSelectedName: true
                onPicked: c => page.selectAccentSwatch(c)
            }
        }

        Field {
            title: I18n.tr("Text highlight colour")
            locked: Boolean(page.ctx && page.ctx.isLocked && page.ctx.isLocked("appearance", "highlightColor"))
            Row {
                spacing: 6
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 14; height: 14; radius: 7
                    color: page.highlightIndex > 0 ? page.accentPalette[page.highlightIndex - 1].c : "transparent"
                    gradient: page.highlightIndex === 0 ? autoHighlightGrad : null
                    border.width: 1
                    border.color: Theme.dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.14)
                    Gradient {
                        id: autoHighlightGrad
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: Theme.autoHighlight.start }
                        GradientStop { position: 1.0; color: Theme.autoHighlight.end }
                    }
                }
                SPopUp {
                    anchors.verticalCenter: parent.verticalCenter
                    model: page.highlightModel
                    current: page.highlightIndex
                    onPicked: i => {
                        if (!page.settings) return;
                        if (i <= 0) page.settings.set("appearance", "highlightColor", "auto");
                        else if (i - 1 < page.accentPalette.length)
                            page.settings.set("appearance", "highlightColor", page.accentPalette[i - 1].c);
                    }
                }
            }
        }
    }

    Card {
        Item {
            width: parent.width
            height: 92

            Label {
                x: Theme.control.inset
                y: 14
                width: 160
                text: I18n.tr("Icon & widget style")
                color: Theme.colors.text
                font.pixelSize: Theme.type.body
                topPadding: 0; leftPadding: 0
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: Theme.control.inset
                y: 12
                spacing: 10
                Repeater {
                    model: [
                        { id: "default", label: I18n.tr("Default") },
                        { id: "dark",    label: I18n.tr("Dark") },
                        { id: "clear",   label: I18n.tr("Clear") },
                        { id: "tinted",  label: I18n.tr("Tinted") }
                    ]
                    delegate: IconStyleTile {
                        required property var modelData
                        tileStyle: modelData.id
                        label: modelData.label
                        tint: modelData.id === "tinted" ? Theme.accent : "transparent"
                        selected: page.iconStyle === modelData.id
                        onClicked: page.setIconStyle(modelData.id)
                    }
                }
            }
        }
        Field {
            visible: page.iconStyle === "clear" || page.iconStyle === "tinted"
            title: page.iconStyle === "clear" ? I18n.tr("Clear icons") : I18n.tr("Tinted icons")
            subtitle: I18n.tr("Automatic follows Light and Dark appearance.")
            SPopUp {
                readonly property var tones: ["auto", "light", "dark"]
                model: [I18n.tr("Automatic"), I18n.tr("Light"), I18n.tr("Dark")]
                current: Math.max(0, tones.indexOf(page.appearanceData.iconStyleTone || "auto"))
                onPicked: i => { if (page.settings) page.settings.set("appearance", "iconStyleTone", tones[i]); }
            }
        }
        Field {
            title: I18n.tr("Icon rendering")
            subtitle: I18n.tr("Lerp tints icons live in the shell. WacOS bakes the Dark, Clear and Tinted looks into the icon cache, as WacOS does.")
            SPopUp {
                model: [I18n.tr("Lerp"), I18n.tr("WacOS")]
                current: page.appearanceData.iconStyleSource === "wacos" ? 1 : 0
                onPicked: i => { if (page.settings) page.settings.set("appearance", "iconStyleSource", i === 1 ? "wacos" : "lerp"); }
            }
        }
        Field {
            title: I18n.tr("Window buttons")
            subtitle: I18n.tr("Glossy traffic lights or plain flat discs.")
            locked: Boolean(page.ctx && page.ctx.isLocked && page.ctx.isLocked("appearance", "trafficLights"))
            SPopUp {
                model: [I18n.tr("Liquid"), I18n.tr("Flat")]
                current: page.appearanceData.trafficLights === "flat" ? 1 : 0
                onPicked: i => { if (page.settings) page.settings.set("appearance", "trafficLights", i === 1 ? "flat" : "liquid"); }
            }
        }
        Field {
            title: I18n.tr("Font")
            subtitle: I18n.tr("Used for labels and menus")
            locked: Boolean(page.ctx && page.ctx.isLocked && page.ctx.isLocked("bar", "fontFamily"))
            SPopUp {
                id: fontPop
                model: ["Inter", "Open Runde", "Noto Sans", "System"]
                current: page.ctx && page.ctx.bar
                         ? Math.max(0, fontPop.model.indexOf(page.ctx.bar.fontFamily))
                         : 0
                onPicked: i => { if (page.ctx) page.ctx.setBar("fontFamily", fontPop.model[i]); }
            }
        }
    }

    Section {
        title: I18n.tr("Windows")

        Field {
            title: I18n.tr("High contrast")
            subtitle: I18n.tr("Near-black or near-white surfaces, stronger borders and text. Accent colours stay.")
            locked: Boolean(page.ctx && page.ctx.isLocked && page.ctx.isLocked("bar", "highContrast"))
            Toggle {
                checked: page.ctx && page.ctx.settings ? page.ctx.settings.bar.highContrast === true : false
                onToggled: v => { if (page.ctx) page.ctx.setBar("highContrast", v); }
            }
        }
        Field {
            title: I18n.tr("Reduce transparency")
            subtitle: I18n.tr("Replace Liquid Glass refraction with a flatter, easier-to-read frost surface.")
            locked: Boolean(page.ctx && page.ctx.isLocked && page.ctx.isLocked("glass", "reduceTransparency"))
            Toggle {
                checked: page.reduceTransparencyOn
                onToggled: v => { if (page.settings) page.settings.set("glass", "reduceTransparency", v); }
            }
        }
        Field {
            title: I18n.tr("Automatic contrast")
            subtitle: I18n.tr("Adapt menu bar, popovers and Spotlight text to the wallpaper behind them.")
            locked: Boolean(page.ctx && page.ctx.isLocked && page.ctx.isLocked("bar", "autoContrast"))
            Toggle {
                checked: page.ctx && page.ctx.settings && page.ctx.settings.bar ? page.ctx.settings.bar.autoContrast !== false : true
                onToggled: v => { if (page.ctx) page.ctx.setBar("autoContrast", v); }
            }
        }
    }

    readonly property bool shadowsOn: appearanceData.windowShadows !== false
    readonly property var shadowPresets: ["lerp", "tahoe", "custom"]
    readonly property string shadowPreset: shadowPresets.indexOf(appearanceData.shadowPreset) >= 0 ? appearanceData.shadowPreset : "lerp"
    readonly property bool shadowCustom: shadowPreset === "custom"
    function shadowNum(key, fallback) { var v = appearanceData[key]; return v === undefined ? fallback : Number(v); }
    function setAppearance(key, value) { if (settings) settings.set("appearance", key, value); }

    Section {
        title: I18n.tr("Window shadows")

        Field {
            title: I18n.tr("Shadows")
            subtitle: I18n.tr("Draw a drop shadow behind windows.")
            Toggle {
                checked: page.shadowsOn
                onToggled: v => page.setAppearance("windowShadows", v)
            }
        }
        Field {
            title: I18n.tr("Style")
            subtitle: I18n.tr("Tahoe matches macOS 26 window shadows exactly, including lighter shadows on background windows.")
            opacity: page.shadowsOn ? 1 : 0.45
            SPopUp {
                enabled: page.shadowsOn
                model: [I18n.tr("Lerp"), I18n.tr("macOS Tahoe"), I18n.tr("Custom")]
                current: page.shadowPresets.indexOf(page.shadowPreset)
                onPicked: i => {
                    page.setAppearance("shadowPreset", page.shadowPresets[i]);
                    if (page.shadowPresets[i] === "tahoe")
                        page.setGlass("frostMenuTint", -1);
                }
            }
        }
        Field {
            title: I18n.tr("Size")
            subtitle: I18n.tr("How far the shadow of the focused window spreads.")
            visible: page.shadowCustom
            opacity: page.shadowsOn ? 1 : 0.45
            Slider {
                width: 200
                enabled: page.shadowsOn
                from: 0; to: 60; stepSize: 1
                leftLabel: I18n.tr("Tight"); rightLabel: I18n.tr("Wide")
                value: page.shadowNum("shadowSize", 18)
                onMoved: v => page.setAppearance("shadowSize", Math.round(v))
            }
        }
        Field {
            title: I18n.tr("Soft falloff")
            subtitle: I18n.tr("Fade the shadow like a Gaussian blur, as on macOS Tahoe.")
            visible: page.shadowCustom
            opacity: page.shadowsOn ? 1 : 0.45
            Toggle {
                enabled: page.shadowsOn
                checked: appearanceData.shadowSoft === true
                onToggled: v => page.setAppearance("shadowSoft", v)
            }
        }
        Field {
            title: I18n.tr("Smaller on inactive windows")
            subtitle: I18n.tr("Give background windows a shorter shadow so the focused one stands out.")
            visible: page.shadowCustom
            opacity: page.shadowsOn ? 1 : 0.45
            Toggle {
                enabled: page.shadowsOn
                checked: page.shadowNum("shadowInactiveSize", -1) >= 0
                onToggled: v => page.setAppearance("shadowInactiveSize", v ? Math.round(page.shadowNum("shadowSize", 18) * 0.5) : -1)
            }
        }
        Field {
            title: I18n.tr("Inactive size")
            visible: page.shadowCustom && page.shadowNum("shadowInactiveSize", -1) >= 0
            opacity: page.shadowsOn ? 1 : 0.45
            Slider {
                width: 200
                enabled: page.shadowsOn
                from: 0; to: 60; stepSize: 1
                leftLabel: I18n.tr("Tight"); rightLabel: I18n.tr("Wide")
                value: Math.max(0, page.shadowNum("shadowInactiveSize", 9))
                onMoved: v => page.setAppearance("shadowInactiveSize", Math.round(v))
            }
        }
        Field {
            title: I18n.tr("Window outline")
            subtitle: I18n.tr("Adds Tahoe's 1 px dark outer border outside the inner light rim.")
            Toggle {
                checked: appearanceData.windowOutline === true
                onToggled: v => {
                    if (v && appearanceData.windowRim !== true && settings)
                        settings.patch("appearance", { windowOutline: true, windowRim: true });
                    else
                        page.setAppearance("windowOutline", v);
                }
            }
        }
        Field {
            title: I18n.tr("Window edge highlight")
            subtitle: I18n.tr("A hairline just inside every window edge.")
            Toggle {
                checked: appearanceData.windowRim === true
                onToggled: v => page.setAppearance("windowRim", v)
            }
        }
    }

    Card {
        Item {
            width: parent.width
            height: scrollCol.height + 24

            Column {
                id: scrollCol
                x: Theme.control.inset
                y: 12
                width: parent.width - 2 * Theme.control.inset
                spacing: 8

                Label {
                    width: parent.width
                    text: I18n.tr("Show scroll bars")
                    color: Theme.colors.text
                    font.pixelSize: Theme.type.body
                    topPadding: 0; leftPadding: 0
                }
                Radio {
                    enabled: page.scrollBarsAvailable
                    text: I18n.tr("When scrolling")
                    checked: page.overlayScrolling
                    onClicked: page.setOverlayScrolling(true)
                }
                Radio {
                    enabled: page.scrollBarsAvailable
                    text: I18n.tr("Always")
                    checked: !page.overlayScrolling
                    onClicked: page.setOverlayScrolling(false)
                }
                Label {
                    visible: !page.scrollBarsAvailable
                    width: parent.width
                    text: I18n.tr("Requires gsettings (GTK desktop schemas) to change scroll-bar visibility.")
                    color: Theme.colors.text2
                    font.pixelSize: Theme.type.small
                    topPadding: 2; leftPadding: 0
                }
            }
        }
    }

    Sheet {
        id: glassSheet
        title: I18n.tr("Liquid Glass")
        primaryText: I18n.tr("Done")

        Card {
            Field {
                title: I18n.tr("Glass style")
                subtitle: I18n.tr("Sets every slider below. Lerp is the default; WacOS and macOS Tahoe use their measured values. Changing a slider makes it Custom.")
                SPopUp {
                    model: [I18n.tr("Lerp"), I18n.tr("WacOS"), I18n.tr("macOS Tahoe"), I18n.tr("Custom")]
                    current: page.glassPresets.indexOf(page.glassPreset)
                    onPicked: i => { if (page.glassPresets[i] !== "custom") page.applyGlassPreset(page.glassPresets[i]); }
                }
            }
            Field {
                title: I18n.tr("Blur")
                subtitle: I18n.tr("Blur the desktop and windows behind the menu bar, Dock, widgets, menus, Spotlight, Control Centre and Settings.")
                locked: Boolean(page.ctx && page.ctx.isLocked && (page.ctx.isLocked("glass", "enabled") || page.ctx.isLocked("glass", "blurEnabled")))
                Toggle {
                    checked: page.blurOn
                    onToggled: v => {
                        page.setGlass("enabled", v);
                        page.setGlass("blurEnabled", v);
                        if (v && page.glassMode === "none") page.setGlass("style", "liquid");
                    }
                }
            }
            Field {
                title: I18n.tr("Blur type")
                subtitle: I18n.tr("Liquid Glass catches the light and refracts; Frost is a flat blur.")
                locked: Boolean(page.ctx && page.ctx.isLocked && page.ctx.isLocked("glass", "style"))
                opacity: page.blurOn ? 1 : 0.45
                SPopUp {
                    enabled: page.blurOn
                    model: [I18n.tr("Liquid Glass"), I18n.tr("Frost")]
                    current: page.glassLiquid ? 0 : 1
                    onPicked: i => page.setGlassStyle(i === 0 ? "liquid" : "frost")
                }
            }
            Field {
                title: I18n.tr("Frost")
                subtitle: I18n.tr("How far the backdrop is blurred.")
                locked: Boolean(page.ctx && page.ctx.isLocked && page.ctx.isLocked("glass", "blur"))
                opacity: page.blurOn ? 1 : 0.45
                Slider {
                    width: 200
                    enabled: page.blurOn
                    from: 0; to: 80; stepSize: 1
                    leftLabel: I18n.tr("Clear"); rightLabel: I18n.tr("Very blurry")
                    value: page.glassNum("blur", 5)
                    resetValue: page.glassDefault("blur")
                    resetStyle: "icon"
                    onMoved: v => page.setGlass("blur", Math.round(v))
                }
            }
            Field {
                title: I18n.tr("Tint")
                subtitle: I18n.tr("How much the glass is filled with black in dark mode, or white in light mode.")
                locked: Boolean(page.ctx && page.ctx.isLocked && page.ctx.isLocked("glass", "opacity"))
                opacity: page.blurOn ? 1 : 0.45
                Slider {
                    width: 200
                    enabled: page.blurOn
                    from: 0; to: 1; stepSize: 0.01
                    leftLabel: I18n.tr("Clear"); rightLabel: I18n.tr("Tinted")
                    value: page.glassTintValue
                    resetValue: page.glassDefault("opacity")
                    resetStyle: "icon"
                    onMoved: v => page.setGlass("opacity", Math.round(v * 100) / 100)
                }
            }
            Field {
                title: I18n.tr("Menus match Tint")
                subtitle: page.glassMode === "frost"
                    ? I18n.tr("On, menus use the Tint above (at least 55% in dark mode), as on macOS Tahoe. Off gives them their own Menu tint.")
                    : I18n.tr("Liquid Glass menus always use the Tint above. Set Blur type to Frost to give menus their own tint.")
                opacity: page.blurOn && page.glassMode === "frost" ? 1 : 0.45
                Toggle {
                    enabled: page.blurOn && page.glassMode === "frost"
                    checked: page.glassMode !== "frost" || page.frostMenuTintValue < 0
                    onToggled: v => page.setGlass("frostMenuTint", v ? -1 : 0.58)
                }
            }
            Field {
                visible: page.glassMode === "frost" && page.frostMenuTintValue >= 0
                title: I18n.tr("Menu tint")
                subtitle: I18n.tr("How much menus are filled with black in dark mode, or white in light mode.")
                opacity: page.blurOn ? 1 : 0.45
                Slider {
                    width: 200
                    enabled: page.blurOn
                    from: 0; to: 1; stepSize: 0.01
                    leftLabel: I18n.tr("Clear"); rightLabel: I18n.tr("Tinted")
                    value: Math.max(0, page.frostMenuTintValue)
                    resetValue: page.glassDefault("frostMenuTint")
                    resetStyle: "icon"
                    onMoved: v => page.setGlass("frostMenuTint", Math.round(v * 100) / 100)
                }
            }
            Field {
                visible: page.glassLiquid
                title: I18n.tr("Refraction")
                subtitle: I18n.tr("How strongly the edges of Liquid Glass bend what is behind them.")
                locked: Boolean(page.ctx && page.ctx.isLocked && page.ctx.isLocked("glass", "liquid"))
                opacity: page.blurOn ? 1 : 0.45
                Slider {
                    width: 200
                    enabled: page.blurOn
                    from: 0; to: 1.6; stepSize: 0.05
                    leftLabel: I18n.tr("Flat"); rightLabel: I18n.tr("Strong")
                    value: page.glassNum("liquid", 1.0)
                    resetValue: page.glassDefault("liquid")
                    resetStyle: "icon"
                    onMoved: v => page.setGlass("liquid", Math.round(v * 100) / 100)
                }
            }
            Field {
                visible: page.glassLiquid
                title: I18n.tr("Edge highlight")
                subtitle: I18n.tr("The light that catches the rim of Liquid Glass.")
                locked: Boolean(page.ctx && page.ctx.isLocked && page.ctx.isLocked("glass", "rim"))
                opacity: page.blurOn ? 1 : 0.45
                Slider {
                    width: 200
                    enabled: page.blurOn
                    from: 0; to: 1; stepSize: 0.01
                    leftLabel: I18n.tr("None"); rightLabel: I18n.tr("Bright")
                    value: page.glassNum("rim", 0.45)
                    resetValue: page.glassDefault("rim")
                    resetStyle: "icon"
                    onMoved: v => page.setGlass("rim", Math.round(v * 100) / 100)
                }
            }
            Field {
                title: I18n.tr("Menu shadow")
                subtitle: I18n.tr("How dark the shadow under menu bar and desktop menus is. macOS Tahoe's is a little stronger than Lerp's.")
                Slider {
                    width: 200
                    from: 0; to: 2; stepSize: 0.05
                    leftLabel: I18n.tr("None"); rightLabel: I18n.tr("Strong")
                    value: page.glassNum("menuShadow", 1.0)
                    resetValue: page.glassDefault("menuShadow")
                    resetStyle: "icon"
                    onMoved: v => page.setGlass("menuShadow", Math.round(v * 100) / 100)
                }
            }
            Field {
                title: I18n.tr("Window blur")
                subtitle: I18n.tr("Blur behind app windows such as Settings, file pickers and app menus.")
                locked: Boolean(page.ctx && page.ctx.isLocked && page.ctx.isLocked("glass", "windowBlur"))
                Slider {
                    width: 200
                    from: 0; to: 80; stepSize: 1
                    leftLabel: I18n.tr("Clear"); rightLabel: I18n.tr("Very blurry")
                    value: page.glassNum("windowBlur", 40)
                    resetValue: page.glassDefault("windowBlur")
                    resetStyle: "icon"
                    onMoved: v => page.setGlass("windowBlur", Math.round(v))
                }
            }
        }
    }
}
