import QtQuick
import QtQuick.Effects
import UI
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
        title: I18n.tr("Geometry")
        footer: I18n.tr("Changes apply to the Dock immediately.")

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
