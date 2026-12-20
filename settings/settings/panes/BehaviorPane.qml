import QtQuick
import UI
import Lerp.Core.I18n

Column {
    id: root

    property var ctx: null
    property bool compact: false
    readonly property var dock: ctx ? ctx.dock : null
    readonly property var hideModes: ["smart", "always", "never"]
    readonly property var fullscreenReveals: ["off", "dwell", "doubleBump"]

    width: parent ? parent.width : 0
    spacing: 10

    function hideModeSubtitle(mode) {
        if (mode === "always")
            return I18n.tr("Always hidden until the pointer touches the screen edge");
        if (mode === "never")
            return I18n.tr("Always visible and reserves screen space");
        return I18n.tr("Hides while a snapped, tiled, maximized or full-screen window reaches it; windows you place by hand never hide it");
    }

    Card {
        Field {
            visible: root.compact
            title: I18n.tr("Dock position on screen")
            subtitle: I18n.tr("Anchored to the bottom edge")
            SPopUp {
                enabled: false
                opacity: 0.55
                label: I18n.tr("Dock position on screen")
                model: [I18n.tr("Bottom")]
                current: 0
            }
        }

        Field {
            visible: root.compact
            title: I18n.tr("Show Dock on")

            SPopUp {
                options: [I18n.tr("All Displays"), I18n.tr("Primary Only")]
                current: root.dock && root.dock.monitor !== "" ? 1 : 0
                enabled: Boolean(root.dock && (root.dock.monitorPrimary || root.dock.monitor))
                onPicked: index => {
                    if (!root.ctx || !root.dock) return;
                    if (index === 0) root.ctx.setDock("monitor", "");
                    else if (root.dock.monitorPrimary) root.ctx.setDock("monitor", root.dock.monitorPrimary);
                }
            }
        }

        Field {
            title: I18n.tr("Automatically hide and show the Dock")
            subtitle: root.compact ? "" : root.hideModeSubtitle(root.dock ? root.dock.hideMode : "smart")

            SPopUp {
                options: [I18n.tr("Smart"), I18n.tr("Always"), I18n.tr("Never")]
                current: root.dock ? Math.max(0, root.hideModes.indexOf(root.dock.hideMode)) : 0
                onPicked: index => {
                    if (root.ctx && index >= 0 && index < root.hideModes.length)
                        root.ctx.setDock("hideMode", root.hideModes[index]);
                }
            }
        }

        Field {
            title: I18n.tr("Show the Dock over full-screen apps")
            subtitle: root.compact ? "" : I18n.tr("Rest the pointer on the bottom edge, or hit it twice. Never while a game holds the pointer, and the game keeps the keyboard until you click the Dock.")

            SPopUp {
                options: [I18n.tr("Off"), I18n.tr("Rest at the edge"), I18n.tr("Hit the edge twice")]
                current: root.dock ? Math.max(0, root.fullscreenReveals.indexOf(root.dock.fullscreenReveal || "dwell")) : 1
                onPicked: index => {
                    if (root.ctx && index >= 0 && index < root.fullscreenReveals.length)
                        root.ctx.setDock("fullscreenReveal", root.fullscreenReveals[index]);
                }
            }
        }

        Field {
            title: I18n.tr("Hide delay")
            visible: !root.compact && Boolean(root.dock && root.dock.hideMode !== "never")

            Slider {
                property int pendingDelay: -1

                from: 0
                to: 1500
                stepSize: 50
                value: root.dock ? root.dock.hideDelay : 450
                leftLabel: I18n.tr("Instant")
                rightLabel: I18n.tr("1.5 s")
                resetValue: 450

                // Slider.released carries no value; buffer moves and commit on release.
                onMoved: v => { pendingDelay = Math.round(v); }
                onReleased: {
                    if (pendingDelay >= 0 && root.ctx)
                        root.ctx.setDock("hideDelay", pendingDelay);
                    pendingDelay = -1;
                }
            }
        }

        Field {
            visible: root.compact
            title: I18n.tr("Show Dock")
            Toggle {
                checked: root.dock ? root.dock.dockEnabled : true
                onToggled: v => { if (root.ctx) root.ctx.setDock("dockEnabled", v); }
            }
        }
    }

    Card {
        visible: !root.compact
        Field {
            title: I18n.tr("Show Dock on")

            SPopUp {
                options: [I18n.tr("All Displays"), I18n.tr("Primary Only")]
                current: root.dock && root.dock.monitor !== "" ? 1 : 0
                enabled: Boolean(root.dock && (root.dock.monitorPrimary || root.dock.monitor))
                onPicked: index => {
                    if (!root.ctx || !root.dock) return;
                    if (index === 0) root.ctx.setDock("monitor", "");
                    else if (root.dock.monitorPrimary) root.ctx.setDock("monitor", root.dock.monitorPrimary);
                }
            }
        }
    }

    Card {
        Field {
            title: I18n.tr("Animate opening applications")
            subtitle: root.compact ? "" : I18n.tr("Icons bounce while an app is launching")

            Toggle {
                label: I18n.tr("Animate opening applications")
                checked: Boolean(root.dock && root.dock.bounceOnLaunch)
                onToggled: v => { if (root.ctx) root.ctx.setDock("bounceOnLaunch", v); }
            }
        }

        Field {
            title: I18n.tr("Show indicators for open applications")

            Toggle {
                label: I18n.tr("Show indicators for open applications")
                checked: Boolean(root.dock && root.dock.showIndicators)
                onToggled: v => { if (root.ctx) root.ctx.setDock("showIndicators", v); }
            }
        }

        Field {
            title: I18n.tr("Show window previews")
            subtitle: root.compact ? "" : I18n.tr("Open windows appear as live previews next to the Trash, each with its app's icon")

            Toggle {
                label: I18n.tr("Show window previews")
                checked: Boolean(root.dock && root.dock.showThumbs)
                onToggled: v => { if (root.ctx) root.ctx.setDock("showThumbs", v); }
            }
        }

        Field {
            visible: Boolean(root.dock && root.dock.showThumbs)
            title: I18n.tr("Only for minimized windows")
            subtitle: root.compact ? "" : I18n.tr("Like macOS: open windows stay in their app's icon, and a window gets its own tile only while it is minimized")

            Toggle {
                label: I18n.tr("Only for minimized windows")
                checked: Boolean(root.dock && root.dock.thumbsMinimizedOnly)
                onToggled: v => { if (root.ctx) root.ctx.setDock("thumbsMinimizedOnly", v); }
            }
        }

        Field {
            visible: !root.compact
            title: I18n.tr("Live window capture")
            subtitle: I18n.tr("Capture open windows for the previews. Turn off and the previews show the app icon instead (Liquid Glass is not affected)")

            Toggle {
                label: I18n.tr("Live window capture")
                checked: Boolean(root.dock && root.dock.windowCapture)
                onToggled: v => { if (root.ctx) root.ctx.setDock("windowCapture", v); }
            }
        }

        Field {
            title: I18n.tr("Show labels")
            subtitle: root.compact ? "" : I18n.tr("Display an app's name when you hover its icon")

            Toggle {
                label: I18n.tr("Show labels")
                checked: Boolean(root.dock && root.dock.showLabels)
                onToggled: v => { if (root.ctx) root.ctx.setDock("showLabels", v); }
            }
        }

        Field {
            title: I18n.tr("Show Trash in the Dock")

            Toggle {
                label: I18n.tr("Show Trash in the Dock")
                checked: Boolean(root.dock && root.dock.showTrash)
                onToggled: v => { if (root.ctx) root.ctx.setDock("showTrash", v); }
            }
        }
    }
}
