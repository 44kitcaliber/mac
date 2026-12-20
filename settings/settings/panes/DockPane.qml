import QtQuick
import QtQuick.Effects
import UI
import Lerp.Core
import Lerp.Core.I18n

Column {
    id: root

    property var ctx: null
    readonly property var dock: ctx ? ctx.dock : null
    readonly property var previewApps: {
        var items = root.dock && root.dock.items ? root.dock.items : [];
        var list = [];
        for (var i = 0; i < items.length && list.length < 6; ++i) {
            var entry = items[i];
            if (entry && entry.kind === "app" && !entry.special)
                list.push(entry);
        }
        return list;
    }

    width: parent ? parent.width : 0
    spacing: 10

    // Dock style: one source per category, mixed freely (DockStyle in LerpCore).
    readonly property var styleSources: ["lerp", "wacos", "tahoe", "custom"]
    readonly property var styleNames: [I18n.tr("Lerp"), I18n.tr("WacOS"), I18n.tr("macOS Tahoe"), I18n.tr("Custom")]
    readonly property var dockData: root.dock ? root.dock.dockData : ({})
    function source(category) { return root.dock ? root.dock.styleSource(category) : "lerp"; }
    function custom(category) { return root.source(category) === "custom"; }
    function num(key, fallback) { var v = root.dockData[key]; return v === undefined || v === null ? fallback : Number(v); }

    Rectangle {
        id: previewBanner

        readonly property var backdrop: Theme.dark ? Theme.tile.dark : Theme.tile.light
        readonly property real baseIconSize: (root.dock ? root.dock.iconSize : 52) * 0.5

        width: parent.width
        height: 150
        radius: Theme.control.cardRadius
        clip: true
        border.width: 1
        border.color: Theme.colors.cardBorder

        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: previewBanner.backdrop.bgTop }
            GradientStop { position: 0.48; color: previewBanner.backdrop.bgMid }
            GradientStop { position: 1.0; color: previewBanner.backdrop.bgBot }
        }

        Rectangle {
            width: parent.width * 1.15
            height: parent.height * 0.9
            x: -parent.width * 0.12
            y: -parent.height * 0.25
            rotation: -14
            radius: height / 2
            color: previewBanner.backdrop.streak
            opacity: 0.55
        }

        Rectangle {
            id: dockPill

            readonly property real fillAlpha: Math.max(0.18, Math.min(0.92, root.dock ? root.dock.glassOpacity : 0.55))

            visible: root.previewApps.length > 0
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 10 + (root.dock ? root.dock.margin : 6) * 0.5
            width: iconRow.implicitWidth + 16
            height: previewBanner.baseIconSize + 12
            radius: (root.dock ? root.dock.cornerRadius : 18) * 0.6
            color: root.dock && root.dock.dockDark
                ? Qt.rgba(0.11, 0.11, 0.13, fillAlpha)
                : Qt.rgba(0.98, 0.98, 1.0, fillAlpha)
            border.width: 1
            border.color: root.dock && root.dock.dockDark
                ? Qt.rgba(1, 1, 1, 0.16)
                : Qt.rgba(0, 0, 0, 0.12)

            Row {
                id: iconRow

                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 6
                height: previewBanner.baseIconSize
                spacing: (root.dock ? root.dock.spacing : 6) * 0.5

                Repeater {
                    model: root.previewApps

                    delegate: Item {
                        id: iconSlot

                        required property var modelData
                        required property int index

                        readonly property real centerIdx: Math.floor((root.previewApps.length - 1) / 2)
                        readonly property real dist: Math.abs(index - centerIdx)
                        readonly property real curve: Math.exp(-0.55 * dist * dist)
                        readonly property real magScale: root.dock && root.dock.magnificationEnabled
                            ? 1 + (Math.max(1, root.dock.magnification) - 1) * curve
                            : 1
                        property real targetSize: previewBanner.baseIconSize * magScale

                        Behavior on targetSize {
                            NumberAnimation {
                                duration: Theme.fast
                                easing.type: Easing.OutCubic
                            }
                        }

                        width: targetSize
                        height: targetSize
                        anchors.bottom: parent.bottom

                        Image {
                            id: iconImg

                            anchors.fill: parent
                            source: root.dock ? root.dock.iconSrc(iconSlot.modelData.icon) : ""
                            sourceSize: Qt.size(128, 128)
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            smooth: true
                            visible: false
                        }

                        MultiEffect {
                            anchors.fill: iconImg
                            source: iconImg
                            colorization: root.dock && root.dock.iconTint ? root.dock.iconTintStrength : 0
                            colorizationColor: root.dock ? root.dock.iconTintColor : Theme.accent
                        }
                    }
                }
            }
        }

        Label {
            visible: root.previewApps.length === 0
            anchors.centerIn: parent
            width: parent.width - 32
            leftPadding: 0
            horizontalAlignment: Text.AlignHCenter
            secondary: false
            color: Theme.readableOn(previewBanner.backdrop.bgMid)
            text: I18n.tr("No Dock apps to preview. Pin apps, or start the desktop shell to see them here.")
        }
    }

    StatusRow {
        visible: Boolean(root.ctx && root.ctx.sourceDock && root.ctx.sourceDock.pinError !== "")
        variant: "warning"
        title: I18n.tr("Could not read Dock pins")
        subtitle: root.ctx && root.ctx.sourceDock ? root.ctx.sourceDock.pinError : ""
    }

    StatusRow {
        visible: Boolean(root.ctx && root.ctx.sourceDock && root.ctx.sourceDock.pickerError !== "")
        variant: "warning"
        title: I18n.tr("Could not add a Dock folder")
        subtitle: root.ctx && root.ctx.sourceDock ? root.ctx.sourceDock.pickerError : ""
    }

    Card {
        Field {
            title: I18n.tr("Size")

            Slider {
                from: 32
                to: 128
                stepSize: 1
                value: root.dock ? root.dock.iconSize : 52
                leftLabel: I18n.tr("Small")
                rightLabel: I18n.tr("Large")
                resetValue: 52
                onMoved: v => {
                    if (root.ctx)
                        root.ctx.setDock("iconSize", Math.round(v));
                }
            }
        }

        Field {
            title: I18n.tr("Magnification")
            subtitle: I18n.tr("Enlarge icons as the pointer moves over them")

            Toggle {
                label: I18n.tr("Magnification")
                checked: Boolean(root.dock && root.dock.magnificationEnabled)
                onToggled: v => {
                    if (root.ctx)
                        root.ctx.setDock("magnificationEnabled", v);
                }
            }
        }

        Field {
            title: I18n.tr("Magnification amount")
            enabled: Boolean(root.dock && root.dock.magnificationEnabled)
            opacity: enabled ? 1 : 0.45

            Slider {
                from: 1.1
                to: 2.5
                stepSize: 0.05
                value: root.dock ? root.dock.magnification : 1.7
                leftLabel: I18n.tr("Min")
                rightLabel: I18n.tr("Max")
                resetValue: 1.7
                onMoved: v => {
                    if (root.ctx)
                        root.ctx.setDock("magnification", v);
                }
            }
        }
    }

    Section {
        title: I18n.tr("Icon Tint")

        Field {
            title: I18n.tr("Tint Dock icons")
            subtitle: I18n.tr("Re-colours every icon with one colour. Works with any icon pack.")

            Toggle {
                label: I18n.tr("Tint Dock icons")
                checked: Boolean(root.dock && root.dock.iconTint)
                onToggled: v => {
                    if (root.ctx)
                        root.ctx.setDock("iconTint", v);
                }
            }
        }

        Field {
            title: I18n.tr("Colour")
            enabled: Boolean(root.dock && root.dock.iconTint)
            opacity: enabled ? 1 : 0.45

            Row {
                spacing: 6
                height: tintField.height

                ColorSwatches {
                    anchors.verticalCenter: parent.verticalCenter
                    colors: root.dock ? root.dock.tintChoices : []
                    current: root.dock ? String(root.dock.iconTintColor) : ""
                    style: "border"
                    onPicked: c => {
                        if (root.ctx)
                            root.ctx.setDock("iconTintColor", c);
                    }
                }

                ColorField {
                    id: tintField

                    width: 110
                    value: root.dock ? root.dock.iconTintColor : String(Theme.accent)
                    onEditingFinished: c => {
                        if (root.ctx)
                            root.ctx.setDock("iconTintColor", c);
                    }
                }
            }
        }

        Field {
            title: I18n.tr("Strength")
            subtitle: I18n.tr("Lower values keep some of the original icon colours")
            enabled: Boolean(root.dock && root.dock.iconTint)
            opacity: enabled ? 1 : 0.45

            Slider {
                from: 0.1
                to: 1.0
                stepSize: 0.05
                value: root.dock ? root.dock.iconTintStrength : 1.0
                leftLabel: I18n.tr("Subtle")
                rightLabel: I18n.tr("Full")
                resetValue: 1.0
                onMoved: v => {
                    if (root.ctx)
                        root.ctx.setDock("iconTintStrength", Math.round(v * 100) / 100);
                }
            }
        }
    }

    Section {
        title: I18n.tr("Style")
        footer: I18n.tr("Each part of the Dock can follow a different style. Custom starts from the style picked before it.")

        Field {
            title: I18n.tr("Dock style")
            subtitle: I18n.tr("Lerp is the original Lerp Dock, WacOS the Dock glass of WacOS, and macOS Tahoe the Dock measured on macOS 26.")
            SPopUp {
                readonly property bool mixed: root.dock ? root.dock.styleOverall === "mixed" : false
                model: mixed ? root.styleNames.concat([I18n.tr("Mixed")]) : root.styleNames
                current: mixed ? root.styleNames.length : Math.max(0, root.styleSources.indexOf(root.dock ? root.dock.styleOverall : "lerp"))
                onPicked: i => { if (root.dock && i < root.styleSources.length) root.dock.pickStylePreset(root.styleSources[i]); }
            }
        }

        Repeater {
            model: [
                { cat: "shader", title: I18n.tr("Glass lens"), sub: I18n.tr("Blur, lens thickness, edge band, dispersion and refraction profile.") },
                { cat: "tint", title: I18n.tr("Tint & material"), sub: I18n.tr("Tint colour and strength, saturation, veil and grain.") },
                { cat: "rim", title: I18n.tr("Rim"), sub: I18n.tr("Edge highlight and outline.") },
                { cat: "geometry", title: I18n.tr("Geometry"), sub: I18n.tr("Icon size, spacing, padding, corner radius and distance from the screen edge. Picking a style sets them.") }
            ]
            delegate: Field {
                required property var modelData
                title: modelData.title
                subtitle: modelData.sub
                SPopUp {
                    model: root.styleNames
                    current: Math.max(0, root.styleSources.indexOf(root.source(modelData.cat)))
                    onPicked: i => { if (root.dock) root.dock.pickStyle(modelData.cat, root.styleSources[i]); }
                }
            }
        }
    }

    Section {
        title: I18n.tr("Custom glass lens")
        visible: root.custom("shader")

        Field {
            title: I18n.tr("Blur")
            Slider {
                from: 0; to: 20; stepSize: 0.5
                value: root.num("customBlur", 6)
                leftLabel: I18n.tr("Clear"); rightLabel: I18n.tr("Frosted")
                onMoved: v => root.ctx && root.ctx.setDock("customBlur", Math.round(v * 2) / 2)
            }
        }
        Field {
            title: I18n.tr("Lens thickness")
            subtitle: I18n.tr("How far the edge pulls the backdrop inward.")
            Slider {
                from: 0; to: 80; stepSize: 1
                value: root.num("customThickness", 55)
                leftLabel: I18n.tr("Flat"); rightLabel: I18n.tr("Thick")
                onMoved: v => root.ctx && root.ctx.setDock("customThickness", Math.round(v))
            }
        }
        Field {
            title: I18n.tr("Edge band")
            subtitle: I18n.tr("Width of the refracting rim.")
            Slider {
                from: 2; to: 30; stepSize: 1
                value: root.num("customBezel", 17)
                leftLabel: I18n.tr("Narrow"); rightLabel: I18n.tr("Wide")
                onMoved: v => root.ctx && root.ctx.setDock("customBezel", Math.round(v))
            }
        }
        Field {
            title: I18n.tr("Dispersion")
            subtitle: I18n.tr("Colour fringe at the refracting edge.")
            Slider {
                from: 0; to: 0.3; stepSize: 0.01
                value: root.num("customDispersion", 0)
                leftLabel: I18n.tr("None"); rightLabel: I18n.tr("Strong")
                onMoved: v => root.ctx && root.ctx.setDock("customDispersion", Math.round(v * 100) / 100)
            }
        }
        Field {
            title: I18n.tr("Refraction profile")
            subtitle: I18n.tr("Squircle bends hard at the very edge and falls off quickly, as on macOS Tahoe.")
            SPopUp {
                model: [I18n.tr("Lerp lens"), I18n.tr("Squircle")]
                current: root.dockData.customProfile === "convex" ? 0 : 1
                onPicked: i => root.ctx && root.ctx.setDock("customProfile", i === 0 ? "convex" : "squircle")
            }
        }
    }

    Section {
        title: I18n.tr("Custom tint & material")
        visible: root.custom("tint")

        Field {
            title: I18n.tr("Follow glass Tint")
            subtitle: I18n.tr("Use the Tint from Appearance, like the rest of the shell.")
            Toggle {
                checked: root.num("customTint", -1) < 0
                onToggled: v => root.ctx && root.ctx.setDock("customTint", v ? -1 : Math.max(0, root.dock ? root.dock.glassOpacity : 0.42))
            }
        }
        Field {
            title: I18n.tr("Tint strength")
            visible: root.num("customTint", -1) >= 0
            Slider {
                from: 0; to: 1; stepSize: 0.01
                value: Math.max(0, root.num("customTint", 0.42))
                leftLabel: I18n.tr("Clear"); rightLabel: I18n.tr("Solid")
                onMoved: v => root.ctx && root.ctx.setDock("customTint", Math.round(v * 100) / 100)
            }
        }
        Field {
            title: I18n.tr("Glass tint colour")
            subtitle: I18n.tr("Use the tint colour from Appearance.")
            Toggle {
                checked: !root.dockData.customTintColor
                onToggled: v => root.ctx && root.ctx.setDock("customTintColor", v ? "" : (root.dockData.darkMode === false ? "#8f8f91" : "#47474a"))
            }
        }
        Field {
            title: I18n.tr("Tint colour")
            visible: !!root.dockData.customTintColor
            ColorField {
                width: 110
                value: root.dockData.customTintColor ? String(root.dockData.customTintColor) : "#47474a"
                onEditingFinished: c => root.ctx && root.ctx.setDock("customTintColor", String(c))
            }
        }
        Field {
            title: I18n.tr("Saturation")
            Slider {
                from: 0; to: 2; stepSize: 0.01
                value: Math.max(0, root.num("customSaturation", 1))
                leftLabel: I18n.tr("Grey"); rightLabel: I18n.tr("Vivid")
                onMoved: v => root.ctx && root.ctx.setDock("customSaturation", Math.round(v * 100) / 100)
            }
        }
        Field {
            title: I18n.tr("Veil")
            subtitle: I18n.tr("A faint white layer over the glass.")
            Slider {
                from: 0; to: 0.2; stepSize: 0.005
                value: root.num("customVeil", 0)
                leftLabel: I18n.tr("None"); rightLabel: I18n.tr("Milky")
                onMoved: v => root.ctx && root.ctx.setDock("customVeil", Math.round(v * 1000) / 1000)
            }
        }
        Field {
            title: I18n.tr("Grain")
            Slider {
                from: 0; to: 0.1; stepSize: 0.0025
                value: Math.max(0, root.num("customGrain", 0))
                leftLabel: I18n.tr("Smooth"); rightLabel: I18n.tr("Grainy")
                onMoved: v => root.ctx && root.ctx.setDock("customGrain", Math.round(v * 10000) / 10000)
            }
        }
    }

    Section {
        title: I18n.tr("Custom rim")
        visible: root.custom("rim")

        Field {
            title: I18n.tr("Edge highlight")
            subtitle: I18n.tr("The light the glass catches along its edge.")
            Slider {
                from: 0; to: 2; stepSize: 0.05
                value: Math.max(0, root.num("customRim", 1))
                leftLabel: I18n.tr("None"); rightLabel: I18n.tr("Bright")
                onMoved: v => root.ctx && root.ctx.setDock("customRim", Math.round(v * 100) / 100)
            }
        }
        Field {
            title: I18n.tr("Outline")
            subtitle: I18n.tr("A thin dark line around the Dock.")
            Slider {
                from: 0; to: 0.5; stepSize: 0.01
                value: root.num("customOutline", 0)
                leftLabel: I18n.tr("None"); rightLabel: I18n.tr("Dark")
                onMoved: v => root.ctx && root.ctx.setDock("customOutline", Math.round(v * 100) / 100)
            }
        }
        Field {
            title: I18n.tr("Top and bottom light")
            subtitle: I18n.tr("A soft gradient ring, brightest at the top.")
            Slider {
                from: 0; to: 0.6; stepSize: 0.01
                value: root.num("customHighlight", 0)
                leftLabel: I18n.tr("None"); rightLabel: I18n.tr("Bright")
                onMoved: v => root.ctx && root.ctx.setDock("customHighlight", Math.round(v * 100) / 100)
            }
        }
        Field {
            title: I18n.tr("Lerp border")
            subtitle: I18n.tr("The hairline border Lerp menus use.")
            Toggle {
                checked: root.dockData.customMenuBorder === true
                onToggled: v => root.ctx && root.ctx.setDock("customMenuBorder", v)
            }
        }
    }

    Section {
        title: I18n.tr("Custom geometry")
        footer: I18n.tr("Changes apply to the Dock immediately.")
        visible: root.custom("geometry")

        Field {
            title: I18n.tr("Side padding")
            Slider {
                from: 0; to: 30; stepSize: 1
                value: root.num("customPadH", 10)
                leftLabel: I18n.tr("Tight"); rightLabel: I18n.tr("Loose")
                onMoved: v => root.ctx && root.ctx.setDock("customPadH", Math.round(v))
            }
        }
        Field {
            title: I18n.tr("Top padding")
            Slider {
                from: 0; to: 30; stepSize: 1
                value: root.num("customPadTop", 8)
                leftLabel: I18n.tr("Tight"); rightLabel: I18n.tr("Loose")
                onMoved: v => root.ctx && root.ctx.setDock("customPadTop", Math.round(v))
            }
        }
        Field {
            title: I18n.tr("Bottom padding")
            Slider {
                from: 0; to: 30; stepSize: 1
                value: root.num("customPadBottom", 9)
                leftLabel: I18n.tr("Tight"); rightLabel: I18n.tr("Loose")
                onMoved: v => root.ctx && root.ctx.setDock("customPadBottom", Math.round(v))
            }
        }

        Field {
            title: I18n.tr("Icon spacing")

            Slider {
                from: 0
                to: 20
                stepSize: 1
                value: root.dock ? root.dock.spacing : 6
                leftLabel: I18n.tr("Tight")
                rightLabel: I18n.tr("Loose")
                resetValue: 6
                onMoved: v => {
                    if (root.ctx)
                        root.ctx.setDock("spacing", Math.round(v));
                }
            }
        }

        Field {
            title: I18n.tr("Distance from screen edge")

            Slider {
                from: 0
                to: 40
                stepSize: 1
                value: root.dock ? root.dock.margin : 6
                leftLabel: I18n.tr("Flush")
                rightLabel: I18n.tr("Floating")
                resetValue: 6
                onMoved: v => {
                    if (root.ctx)
                        root.ctx.setDock("margin", Math.round(v));
                }
            }
        }

        Field {
            title: I18n.tr("Corner radius")

            Slider {
                from: 0
                to: 32
                stepSize: 1
                value: root.dock ? root.dock.cornerRadius : 18
                leftLabel: I18n.tr("Square")
                rightLabel: I18n.tr("Round")
                resetValue: 18
                onMoved: v => {
                    if (root.ctx)
                        root.ctx.setDock("cornerRadius", Math.round(v));
                }
            }
        }
    }
}
