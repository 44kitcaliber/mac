import QtQuick
import Quickshell.Io
import UI
import "../.."
import LerpCore
import LerpCore.I18n

PageBase {
    id: page
    title: I18n.tr("Trackpad")
    description: I18n.tr("Tap to click, scrolling, typing behaviour and gestures.")
    helpLabel: I18n.tr("Trackpad Help")
    helpUrl: "https://wiki.hypr.land/Configuring/Variables/#touchpad"
    footerRight: [
        Button {
            text: I18n.tr("Set Up Bluetooth Trackpad…")
            onClicked: if (page.ctx) page.ctx.push("bluetooth")
        }
    ]

    readonly property string inputScript: Paths.asset("input-ctl.sh")

    property int activeTab: 0
    property bool clickfinger: true
    property bool tapAndDrag: true
    property bool swipeEnabled: true
    property int swipeDistance: 700
    property string actionError: ""

    function refreshStatus() {
        if (!statusProc.running) statusProc.running = true;
    }

    function applyTouchpad(key, value) {
        page.actionError = "";
        applyProc.command = ["sh", page.inputScript, "set-touchpad", key, String(value)];
        applyProc.running = true;
    }

    function setClickfinger(on) {
        page.clickfinger = on;
        page.applyTouchpad("clickfinger_behavior", on ? "true" : "false");
    }

    function setTapAndDrag(on) {
        page.tapAndDrag = on;
        page.applyTouchpad("tap_and_drag", on ? "true" : "false");
    }

    function setSwipeEnabled(on) {
        page.swipeEnabled = on;
        page.applyTouchpad("workspace_swipe", on ? "true" : "false");
    }

    function setSwipeDistance(v) {
        page.swipeDistance = v;
        swipeTimer.restart();
    }

    Component.onCompleted: page.refreshStatus()

    Timer {
        id: swipeTimer
        interval: 120
        onTriggered: page.applyTouchpad("workspace_swipe_distance", String(page.swipeDistance))
    }

    Process {
        id: statusProc
        command: ["sh", page.inputScript, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var d = JSON.parse(String(text || "{}"));
                    if (d.clickfinger !== undefined) page.clickfinger = d.clickfinger === true;
                    if (d.tapAndDrag !== undefined) page.tapAndDrag = d.tapAndDrag === true;
                    if (d.swipeEnabled !== undefined) page.swipeEnabled = d.swipeEnabled === true;
                    var dist = Number(d.swipeDistance);
                    if (isFinite(dist) && dist >= 200 && dist <= 1200) page.swipeDistance = Math.round(dist);
                } catch (e) {}
            }
        }
    }

    Process {
        id: applyProc
        command: []
        stderr: StdioCollector {
            onStreamFinished: {
                var msg = String(text || "").trim();
                if (msg !== "") page.actionError = msg;
            }
        }
        onExited: (code, status) => {
            if (code === 0) page.actionError = "";
            else if (page.actionError === "")
                page.actionError = I18n.tr("Could not apply trackpad option (Hyprland session required).");
        }
    }

    TrackpadPreview {
        width: parent.width
        tab: page.activeTab
    }

    Segmented {
        width: parent.width
        label: I18n.tr("Trackpad sections")
        model: [I18n.tr("Point & Click"), I18n.tr("Scroll & Zoom"), I18n.tr("More Gestures")]
        current: page.activeTab
        onPicked: i => page.activeTab = i
    }

    Card {
        visible: page.activeTab === 0

        Field {
            title: I18n.tr("Tracking speed")
            Slider {
                label: I18n.tr("Tracking speed")
                resetValue: 0
                leftLabel: I18n.tr("Slow")
                rightLabel: I18n.tr("Fast")
                from: -1
                to: 1
                value: page.ctx && page.ctx.bar && page.ctx.bar.mouseSens !== undefined ? page.ctx.bar.mouseSens : 0
                onMoved: v => { if (page.ctx) page.ctx.setBar("mouseSens", v); }
            }
        }
        Field {
            title: I18n.tr("Secondary click")
            SPopUp {
                label: I18n.tr("Secondary click")
                model: [I18n.tr("Click or Tap with Two Fingers"), I18n.tr("Click in Bottom Right Corner")]
                current: page.clickfinger ? 0 : 1
                onActivated: i => page.setClickfinger(i === 0)
            }
        }
        Field {
            title: I18n.tr("Tap to click")
            subtitle: I18n.tr("Tap with one finger")
            Toggle {
                checked: page.ctx && page.ctx.bar && page.ctx.bar.tpTap !== undefined ? page.ctx.bar.tpTap : true
                onToggled: v => { if (page.ctx) page.ctx.setBar("tpTap", v); }
            }
        }
        Field {
            title: I18n.tr("Tap and drag")
            subtitle: I18n.tr("Double-tap and hold to drag items")
            Toggle {
                checked: page.tapAndDrag
                onToggled: v => page.setTapAndDrag(v)
            }
        }
    }

    Card {
        visible: page.activeTab === 1

        Field {
            title: I18n.tr("Natural scrolling")
            subtitle: I18n.tr("Content tracks finger movement")
            Toggle {
                checked: page.ctx && page.ctx.bar && page.ctx.bar.tpNatural !== undefined ? page.ctx.bar.tpNatural : true
                onToggled: v => { if (page.ctx) page.ctx.setBar("tpNatural", v); }
            }
        }
        Field {
            title: I18n.tr("Scrolling speed")
            Slider {
                label: I18n.tr("Scrolling speed")
                resetValue: 0.7
                leftLabel: I18n.tr("Slow")
                rightLabel: I18n.tr("Fast")
                from: 0.2
                to: 2
                value: page.ctx && page.ctx.bar && page.ctx.bar.tpScroll !== undefined ? page.ctx.bar.tpScroll : 0.7
                onMoved: v => { if (page.ctx) page.ctx.setBar("tpScroll", v); }
            }
        }
        Field {
            title: I18n.tr("Ignore trackpad while typing")
            subtitle: I18n.tr("Disable touchpad input while typing")
            Toggle {
                checked: page.ctx && page.ctx.bar && page.ctx.bar.tpDwt !== undefined ? page.ctx.bar.tpDwt : true
                onToggled: v => { if (page.ctx) page.ctx.setBar("tpDwt", v); }
            }
        }
    }

    Card {
        visible: page.activeTab === 2

        Field {
            title: I18n.tr("Swipe between workspaces")
            subtitle: I18n.tr("Swipe left or right with three fingers")
            Toggle {
                checked: page.swipeEnabled
                onToggled: v => page.setSwipeEnabled(v)
            }
        }
        Field {
            title: I18n.tr("Swipe travel distance")
            subtitle: I18n.tr("Distance required to switch workspaces")
            Slider {
                label: I18n.tr("Swipe travel distance")
                resetValue: 700
                leftLabel: I18n.tr("Short")
                rightLabel: I18n.tr("Long")
                from: 250
                to: 1100
                stepSize: 50
                value: page.swipeDistance
                onMoved: v => page.setSwipeDistance(Math.round(v))
            }
        }
    }

    Label {
        visible: page.actionError !== ""
        text: page.actionError
        color: Theme.colors.danger
        wrapMode: Text.WordWrap
    }
}
