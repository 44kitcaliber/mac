import QtQuick
import UI
import "../.."
import "../../DisplayHelpers.js" as DisplayHelpers
import Lerp.Core
import Lerp.Core.I18n

PageBase {
    id: page
    title: DisplayHelpers.displayName(page.monitor, I18n.tr("Display"))
    description: I18n.tr("Resolution, refresh rate and output details.")
    helpLabel: I18n.tr("Display Help")
    footerRight: [
        Button {
            text: I18n.tr("Back to Displays")
            onClicked: if (page.ctx) page.ctx.pop()
        },
        Button {
            text: I18n.tr("Refresh")
            onClicked: if (page.dock) page.dock.refreshMons()
        }
    ]

    readonly property string output: routeProps && routeProps.name !== undefined ? String(routeProps.name) : ""
    readonly property var dock: ctx ? ctx.dock : null
    readonly property var bar: ctx ? ctx.bar : null
    readonly property var monitor: {
        var list = page.dock ? page.dock.monList : [];
        for (var i = 0; i < list.length; i++)
            if (list[i].name === page.output) return list[i];
        return null;
    }
    readonly property url wallpaperUrl: {
        var p = DisplayHelpers.wallpaperPath(page.bar, page.dock);
        return p !== "" ? Paths.fileUrl(p) : "";
    }
    // Read the facade snapshot directly to tell "not loaded" from "disconnected".
    readonly property var displayState: page.ctx && page.ctx.sourceDock ? page.ctx.sourceDock.displayState : null
    readonly property bool displaysLoaded: !!(page.displayState && page.displayState.monList !== undefined)
    property string selRes: page.monitor ? page.monitor.width + "x" + page.monitor.height : ""
    readonly property var dockSettings: {
        if (!page.ctx || !page.ctx.settings) return ({});
        page.ctx.settings.generation;
        return page.ctx.settings.forScreen("dock", page.output);
    }
    function dockVal(key, fallback) {
        var v = page.dockSettings ? page.dockSettings[key] : undefined;
        return v === undefined ? fallback : v;
    }
    function primaryMonitor() {
        var list = page.dock ? page.dock.monList : [];
        var p = page.dock ? (page.dock.monitorPrimary || page.dock.monitor) : "";
        for (var i = 0; i < list.length; i++) if (list[i].name === p) return list[i];
        return list.length > 0 ? list[0] : null;
    }
    function logicalW(m) { return Math.round(m.width / (m.scale || 1)); }
    function logicalH(m) { return Math.round(m.height / (m.scale || 1)); }
    function place(side) {
        var p = page.primaryMonitor(), m = page.monitor;
        if (!p || !m || p.name === m.name || !page.dock) return;
        var x = p.x, y = p.y;
        if (side === "right") x = p.x + logicalW(p);
        else if (side === "left") x = p.x - logicalW(m);
        else if (side === "above") y = p.y - logicalH(m);
        else if (side === "below") y = p.y + logicalH(m);
        page.dock.tryPosition(m.name, x + "x" + y);
    }
    function setDock(key, value) {
        if (page.ctx && page.output !== "")
            page.ctx.setDockForScreen(page.output, key, value);
    }

    readonly property var modes: DisplayHelpers.parseModes(page.monitor)
    readonly property var resolutions: DisplayHelpers.resolutionsFor(page.modes, page.monitor)
    readonly property var rates: DisplayHelpers.ratesFor(page.modes, page.selRes, page.monitor)
    readonly property bool pending: page.dock && page.output !== "" && page.dock.pendingOut === page.output
    property real draftScale: 0
    property string draftScaleOut: ""
    readonly property real pendingScale: (page.pending && Number(page.dock.pendingScale) > 0)
        ? Number(page.dock.pendingScale) : 0
    readonly property real shownScale: {
        if (page.pendingScale > 0) return page.pendingScale;
        if (page.draftScale > 0 && page.draftScaleOut === page.output) return page.draftScale;
        return 0;
    }
    readonly property var scales: DisplayHelpers.scalesFor(page.monitor, page.shownScale)
    readonly property var savedOpt: (page.dock && page.dock.displayOptions && page.output !== ""
        && page.dock.displayOptions[page.output]) ? page.dock.displayOptions[page.output] : ({})
    readonly property int curBitdepth: page.savedOpt.bitdepth === 10
        ? 10 : (page.savedOpt.bitdepth === 8 ? 8 : (page.monitor && page.monitor.bitdepth === 10 ? 10 : 8))
    readonly property string curCm: page.savedOpt.cm
        || (page.monitor && page.monitor.colorManagement ? page.monitor.colorManagement : "srgb")
    readonly property int curVrr: page.savedOpt.vrr !== undefined
        ? Number(page.savedOpt.vrr) : (page.monitor && page.monitor.vrr === true ? 1 : 0)
    readonly property var cmValues: ["srgb", "wide", "hdr", "hdredid"]

    Timer {
        id: draftScaleTimer
        interval: 1500
        onTriggered: { page.draftScale = 0; page.draftScaleOut = ""; }
    }

    Connections {
        target: page.dock
        function onPendingOutChanged() {
            if (!page.dock || page.dock.pendingOut === "") {
                draftScaleTimer.stop();
                page.draftScale = 0;
                page.draftScaleOut = "";
            }
        }
    }

    function applyScale(scale) {
        if (!page.dock || !page.monitor) return;
        page.draftScale = scale;
        page.draftScaleOut = page.monitor.name;
        draftScaleTimer.restart();
        page.dock.setScale(page.monitor.name, scale);
    }

    function applyMode(res, hz) {
        if (!page.dock || !page.monitor) return;
        var h = DisplayHelpers.bestHz(page.modes, res, hz);
        page.selRes = res;
        page.dock.tryMode(page.monitor.name, res + "@" + Number(h).toFixed(2));
    }

    IpcWaiter {
        id: displayWaiter
        interval: 4000
        hasData: page.displaysLoaded
    }

    function retryDisplay() {
        if (!page.displaysLoaded) displayWaiter.start();
        if (page.dock) page.dock.refreshMons();
    }
    function resyncRes() { page.selRes = page.monitor ? page.monitor.width + "x" + page.monitor.height : ""; }

    Component.onCompleted: page.retryDisplay()
    onRoutePropsChanged: page.resyncRes()
    // Resync selRes from the snapshot after a revert or rejected tryMode.
    onMonitorChanged: page.resyncRes()

    DisplayRevertBanner {
        visible: page.pending
        dock: page.dock
        onVisibleChanged: if (visible) page.scrollToTop()
    }

    DisplayHero {
        builtIn: DisplayHelpers.isBuiltIn(page.output)
        wallpaperUrl: page.wallpaperUrl
        title: page.monitor
               ? DisplayHelpers.displayName(page.monitor, page.output)
               : (page.output !== "" ? page.output : I18n.tr("Display"))
        monitor: page.monitor
        maxTextWidth: page.contentWidth - 20
    }

    Divider { width: parent.width }

    StatusRow {
        visible: !page.displaysLoaded
        width: parent.width
        busy: !displayWaiter.failed
        variant: displayWaiter.failed ? "warning" : "neutral"
        title: displayWaiter.failed
               ? I18n.tr("Could not read this display")
               : I18n.tr("Reading display…")
        subtitle: displayWaiter.failed
                  ? I18n.tr("The shell's live display query did not answer. This output is unknown, not disconnected.")
                  : I18n.tr("Waiting for the shell's display snapshot.")
        Button { visible: displayWaiter.failed; text: I18n.tr("Refresh"); onClicked: page.retryDisplay() }
    }

    Card {
        visible: page.displaysLoaded
        Field {
            visible: page.monitor === null
            title: I18n.tr("Unavailable output")
            subtitle: I18n.tr("This output is no longer connected.")
        }
        Field {
            visible: page.monitor !== null
            title: I18n.tr("Resolution")
            SPopUp {
                model: page.resolutions.map(function (r) {
                    return r.w + " × " + r.h + (r.custom ? I18n.tr("  (current)") : "");
                })
                current: {
                    for (var i = 0; i < page.resolutions.length; i++)
                        if (page.resolutions[i].key === page.selRes) return i;
                    return 0;
                }
                onPicked: i => {
                    var r = page.resolutions[i];
                    if (!r || r.custom) return;
                    page.applyMode(r.key, page.monitor ? page.monitor.refreshRate : r.hz);
                }
            }
        }
        Field {
            visible: page.monitor !== null
            title: I18n.tr("Refresh Rate")
            SPopUp {
                model: page.rates.map(function (h) { return h + " Hz"; })
                current: {
                    if (!page.monitor) return 0;
                    var i = page.rates.indexOf(Math.round(page.monitor.refreshRate));
                    return i < 0 ? 0 : i;
                }
                onPicked: i => {
                    if (!page.monitor || page.rates.length === 0) return;
                    page.applyMode(page.selRes, page.rates[i]);
                }
            }
        }
        Field {
            visible: page.monitor !== null
            title: I18n.tr("Scale")
            SPopUp {
                model: page.scales.map(DisplayHelpers.scaleLabel)
                current: DisplayHelpers.scaleIndexFor(page.scales, page.monitor, page.shownScale)
                onPicked: i => {
                    if (i >= 0 && i < page.scales.length)
                        page.applyScale(page.scales[i]);
                }
            }
        }
        Field {
            visible: page.monitor !== null
            title: I18n.tr("Color Depth")
            SPopUp {
                model: [I18n.tr("8-bit"), I18n.tr("10-bit")]
                current: page.curBitdepth === 10 ? 1 : 0
                onPicked: i => {
                    if (page.dock && page.monitor)
                        page.dock.setDisplayOption(page.monitor.name, "bitdepth", i === 1 ? 10 : 8);
                }
            }
        }
        Field {
            visible: !!(page.monitor && page.monitor.hdrCapable === true)
            title: I18n.tr("High Dynamic Range")
            subtitle: I18n.tr("Keep HDR active on the desktop. Fullscreen HDR apps still switch automatically when off.")
            Toggle {
                checked: page.curCm === "hdr" || page.curCm === "hdredid"
                onToggled: v => {
                    if (page.dock && page.monitor)
                        page.dock.setDisplayOption(page.monitor.name, "cm", v ? "hdr" : "srgb");
                }
            }
        }
        Field {
            visible: !!(page.monitor && page.monitor.hdrCapable === true)
            title: I18n.tr("Color Profile")
            SPopUp {
                model: [I18n.tr("SDR (sRGB)"), I18n.tr("Wide Color"), I18n.tr("HDR"), I18n.tr("HDR (EDID)")]
                current: {
                    var idx = page.cmValues.indexOf(page.curCm);
                    return idx < 0 ? 0 : idx;
                }
                onPicked: i => {
                    if (page.dock && page.monitor && i >= 0 && i < page.cmValues.length)
                        page.dock.setDisplayOption(page.monitor.name, "cm", page.cmValues[i]);
                }
            }
        }
        Field {
            visible: !!(page.monitor && page.monitor.vrrCapable === true)
            title: I18n.tr("Variable Refresh Rate")
            SPopUp {
                model: [I18n.tr("Off"), I18n.tr("Always On"), I18n.tr("Fullscreen Only")]
                current: Math.max(0, Math.min(2, page.curVrr))
                onPicked: i => {
                    if (page.dock && page.monitor)
                        page.dock.setDisplayOption(page.monitor.name, "vrr", i);
                }
            }
        }
        Field {
            visible: page.monitor !== null && page.primaryMonitor() !== null
                     && page.primaryMonitor().name !== page.output
            title: I18n.tr("Position")
            subtitle: I18n.tr("Place this display next to the main display")
            Row {
                spacing: 6
                Button { text: I18n.tr("Left"); onClicked: page.place("left") }
                Button { text: I18n.tr("Right"); onClicked: page.place("right") }
                Button { text: I18n.tr("Above"); onClicked: page.place("above") }
                Button { text: I18n.tr("Below"); onClicked: page.place("below") }
            }
        }
        Field {
            visible: page.monitor !== null
            title: I18n.tr("Rotation")
            Label {
                width: implicitWidth
                text: page.monitor ? I18n.tr(DisplayHelpers.rotationName(page.monitor.transform)) : ""
                color: Theme.colors.text2
                font.pixelSize: Theme.type.body
                topPadding: 0; leftPadding: 0
            }
        }
        Field {
            visible: page.monitor !== null && page.dock && page.dock.monList.length > 1
            title: I18n.tr("Main Display")
            subtitle: page.dock && (page.dock.monitorPrimary || page.dock.monitor) === page.output
                      ? I18n.tr("Yes") : I18n.tr("No")
            Button {
                text: I18n.tr("Make Main")
                enabled: page.dock && (page.dock.monitorPrimary || page.dock.monitor) !== page.output
                onClicked: if (page.dock) page.dock.setPrimary(page.output)
            }
        }
    }

    Section {
        visible: page.monitor !== null && page.output !== ""
        title: I18n.tr("Dock on this display")
        subtitle: I18n.tr("Overrides the global Dock for this output. Other displays keep the global values.")

        Field {
            title: I18n.tr("Dock size")
            Slider {
                width: 200; from: 32; to: 96; stepSize: 1
                value: page.dockVal("iconSize", 52)
                onMoved: v => page.setDock("iconSize", Math.round(v))
            }
        }
        Field {
            title: I18n.tr("Magnification")
            Toggle {
                checked: page.dockVal("magnificationEnabled", true)
                onToggled: v => page.setDock("magnificationEnabled", v)
            }
        }
        Field {
            title: I18n.tr("Magnification amount")
            Slider {
                width: 200; from: 1.1; to: 2.5; stepSize: 0.05
                enabled: page.dockVal("magnificationEnabled", true)
                opacity: enabled ? 1 : 0.45
                value: page.dockVal("magnification", 1.7)
                onMoved: v => page.setDock("magnification", v)
            }
        }
        Field {
            title: I18n.tr("Icon spacing")
            Slider {
                width: 200; from: 0; to: 20; stepSize: 1
                value: page.dockVal("spacing", 6)
                onMoved: v => page.setDock("spacing", Math.round(v))
            }
        }
        Field {
            title: I18n.tr("Auto-hide")
            SPopUp {
                model: [I18n.tr("Smart"), I18n.tr("Always"), I18n.tr("Never")]
                current: page.dockVal("hideMode", "smart") === "always" ? 1
                         : (page.dockVal("hideMode", "smart") === "never" ? 2 : 0)
                onPicked: i => page.setDock("hideMode", ["smart", "always", "never"][i])
            }
        }
        Field {
            title: I18n.tr("Show labels")
            Toggle {
                checked: page.dockVal("showLabels", true)
                onToggled: v => page.setDock("showLabels", v)
            }
        }
        Field {
            title: I18n.tr("Window previews")
            Toggle {
                checked: page.dockVal("showThumbs", true)
                onToggled: v => page.setDock("showThumbs", v)
            }
        }
        Field {
            title: I18n.tr("Previews only for minimized windows")
            visible: page.dockVal("showThumbs", true)
            Toggle {
                checked: page.dockVal("thumbsMinimizedOnly", true)
                onToggled: v => page.setDock("thumbsMinimizedOnly", v)
            }
        }
        Field {
            title: I18n.tr("Open-app indicators")
            Toggle {
                checked: page.dockVal("showIndicators", true)
                onToggled: v => page.setDock("showIndicators", v)
            }
        }
    }
}
