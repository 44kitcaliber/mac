import QtQuick
import UI
import "../.."
import LerpCore
import LerpCore.I18n

PageBase {
    id: page
    title: I18n.tr("Menu Bar")
    description: I18n.tr("Menu bar appearance, clock, controls, screenshots and recording.")
    helpLabel: I18n.tr("Menu Bar Help")
    footerRight: [
        Button {
            variant: resetCcConfirm.armed ? "destructive" : "secondary"
            text: resetCcConfirm.armed ? I18n.tr("Confirm Reset") : I18n.tr("Reset Control Centre…")
            onClicked: page.resetControlCenter()
        }
    ]

    readonly property bool hasBattery: BatteryService.present

    readonly property int placementCount: page.ctx && page.ctx.bar ? page.ctx.bar.barPluginWidgets.length : 0

    readonly property color tintBlue: Qt.rgba(0.24, 0.61, 1.0, 1.0)
    readonly property color tintGreen: Qt.rgba(0.30, 0.85, 0.39, 1.0)
    readonly property color tintPurple: Qt.rgba(0.49, 0.48, 1.0, 1.0)
    readonly property color tintRed: Qt.rgba(1.0, 0.37, 0.49, 1.0)
    readonly property color tintOrange: Qt.rgba(1.0, 0.62, 0.04, 1.0)
    readonly property color tintGrey: Qt.rgba(0.72, 0.72, 0.75, 1.0)

    IpcWaiter {
        id: placementWaiter
        process: page.ctx && page.ctx.sourceBar ? page.ctx.sourceBar.placementQuery : null
        hasData: page.placementCount > 0
    }
    ConfirmTimer { id: resetCcConfirm }

    function ccHas(id) {
        return page.ctx && page.ctx.bar ? page.ctx.bar.ccControls.indexOf(id) >= 0 : false;
    }

    function setCcControl(id, on) {
        if (!page.ctx || !page.ctx.bar) return;
        var cl = page.ctx.bar.ccControls.filter(function (x) { return x !== id; });
        if (on) cl.push(id);
        page.ctx.setBar("ccControls", cl);
    }

    function resetControlCenter() {
        if (!page.ctx || !resetCcConfirm.check()) return;
        page.ctx.setBar("ccControls", page.ctx.defaultCcControls.slice());
    }

    function readPlacements() {
        if (!page.ctx || !page.ctx.sourceBar) return;
        placementWaiter.start();
        page.ctx.sourceBar.refreshPlugins();
    }

    Component.onCompleted: page.readPlacements()

    Card {
        Field {
            title: I18n.tr("Show menu bar")
            Toggle {
                checked: ctx.bar ? ctx.bar.barEnabled : true
                onToggled: v => { if (ctx.bar) ctx.setBar("barEnabled", v); }
            }
        }
        Field {
            title: I18n.tr("Show the menu bar over full-screen apps")
            subtitle: I18n.tr("Rest the pointer on the top edge, or hit it twice. Never while a game holds the pointer.")
            SPopUp {
                label: I18n.tr("Show the menu bar over full-screen apps")
                model: [I18n.tr("Off"), I18n.tr("Rest at the edge"), I18n.tr("Hit the edge twice")]
                current: ctx.bar ? Math.max(0, ["off", "dwell", "doubleBump"].indexOf(ctx.bar.fullscreenReveal || "dwell")) : 1
                onActivated: i => ctx.setBar("fullscreenReveal", ["off", "dwell", "doubleBump"][i])
            }
        }
        Field {
            title: I18n.tr("Menu bar background")
            subtitle: I18n.tr("Transparent follows the wallpaper; Solid matches appearance")
            SPopUp {
                label: I18n.tr("Menu bar background")
                model: [I18n.tr("Transparent"), I18n.tr("Solid")]
                current: ctx.bar && ctx.bar.barBackgroundMode === "solid" ? 1 : 0
                onActivated: i => ctx.setBar("barBackgroundMode", i === 1 ? "solid" : "transparent")
            }
        }
        Field {
            title: I18n.tr("Menu bar logo")
            SPopUp {
                label: I18n.tr("Menu bar logo")
                model: [I18n.tr("Arch"), I18n.tr("Lerp"), I18n.tr("Custom")]
                current: !ctx.bar || ctx.bar.barLogoMode === "arch" ? 0
                         : (ctx.bar.barLogoMode === "lerp" ? 1 : 2)
                onActivated: i => {
                    if (ctx.bar) ctx.setBar("barLogoMode", ["arch", "lerp", "custom"][i]);
                }
            }
        }
        Field {
            visible: ctx.bar && ctx.bar.barLogoMode === "custom"
            title: I18n.tr("Custom image path")
            subtitle: I18n.tr("Enter a local image path (PNG, SVG, or other supported format)")
            Row {
                spacing: 8
                TextField {
                    id: barLogoPathInput
                    width: 200
                    placeholder: "~/Pictures/logo.png"
                    text: ctx.bar ? ctx.bar.barCustomLogoPath : ""
                    onEditingFinished: { if (ctx.bar) ctx.setBar("barCustomLogoPath", text); }
                    Connections {
                        target: ctx.bar
                        function onBarCustomLogoPathChanged() {
                            if (ctx.bar && barLogoPathInput.text !== ctx.bar.barCustomLogoPath)
                                barLogoPathInput.text = ctx.bar.barCustomLogoPath;
                        }
                    }
                }
                Button {
                    text: I18n.tr("Clear")
                    onClicked: { if (ctx.bar) ctx.setBar("barCustomLogoPath", ""); }
                }
            }
        }
    }

    Item { width: parent.width; height: 10 }
    Label {
        header: true
        text: I18n.tr("Menus")
    }

    // Menu label inset (all bar menus) and the Help-menu style sources (Mac/components/HelpSearch.js),
    // like the Dock style sources: Lerp keeps the plain Help menu; macOS Tahoe adds the search.
    Card {
        Field {
            title: I18n.tr("Menu label inset")
            subtitle: I18n.tr("Where menu labels, check marks and icons start inside the highlight.")
            SPopUp {
                label: I18n.tr("Menu label inset")
                model: [I18n.tr("macOS Tahoe (9 px)"), I18n.tr("Lerp (16 px)")]
                current: ctx.bar && ctx.bar.menuLabelInset === "lerp" ? 1 : 0
                onActivated: i => ctx.setBar("menuLabelInset", i === 1 ? "lerp" : "tahoe")
            }
        }
        Field {
            title: I18n.tr("Help menu style")
            subtitle: I18n.tr("macOS Tahoe adds a search field to every app's Help menu that finds items in all of its menus.")
            SPopUp {
                readonly property string search: ctx.bar ? ctx.bar.helpSearchStyle : "lerp"
                readonly property string pointer: ctx.bar ? ctx.bar.helpPointerStyle : "lerp"
                readonly property string backing: ctx.bar ? ctx.bar.helpBackingStyle : "lerp"
                readonly property bool mixed: search !== pointer || search !== backing
                label: I18n.tr("Help menu style")
                model: mixed ? [I18n.tr("Lerp"), I18n.tr("macOS Tahoe"), I18n.tr("Mixed")] : [I18n.tr("Lerp"), I18n.tr("macOS Tahoe")]
                current: mixed ? 2 : (search === "tahoe" ? 1 : 0)
                onActivated: i => {
                    if (!ctx.bar || i > 1) return;
                    ctx.setBar("helpSearchStyle", i === 1 ? "tahoe" : "lerp");
                    ctx.setBar("helpPointerStyle", i === 1 ? "tahoe" : "lerp");
                    ctx.setBar("helpBackingStyle", i === 1 ? "tahoe" : "lerp");
                }
            }
        }
        Field {
            title: I18n.tr("Search field")
            subtitle: I18n.tr("Lerp: no search field. macOS Tahoe: search menu items from the Help menu.")
            SPopUp {
                label: I18n.tr("Search field")
                model: [I18n.tr("Lerp"), I18n.tr("macOS Tahoe")]
                current: ctx.bar && ctx.bar.helpSearchStyle === "tahoe" ? 1 : 0
                onActivated: i => ctx.setBar("helpSearchStyle", i === 1 ? "tahoe" : "lerp")
            }
        }
        Field {
            visible: ctx.bar && ctx.bar.helpSearchStyle === "tahoe"
            title: I18n.tr("Show item")
            subtitle: I18n.tr("Selecting a result opens its menu and highlights the item. macOS Tahoe also points at it with an animated arrow.")
            SPopUp {
                label: I18n.tr("Show item")
                model: [I18n.tr("Lerp"), I18n.tr("macOS Tahoe")]
                current: ctx.bar && ctx.bar.helpPointerStyle === "tahoe" ? 1 : 0
                onActivated: i => ctx.setBar("helpPointerStyle", i === 1 ? "tahoe" : "lerp")
            }
        }
        Field {
            visible: ctx.bar && ctx.bar.helpSearchStyle === "tahoe"
            title: I18n.tr("Dim background while showing items")
            subtitle: I18n.tr("Lerp backs the Help menu with a dark layer while it shows an item's menu behind it. macOS Tahoe does not dim.")
            Toggle {
                checked: ctx.bar ? ctx.bar.helpBackingStyle !== "tahoe" : true
                onToggled: v => { if (ctx.bar) ctx.setBar("helpBackingStyle", v ? "lerp" : "tahoe"); }
            }
        }
    }

    Item { width: parent.width; height: 10 }
    Label {
        header: true
        text: I18n.tr("Menu Bar Controls")
    }

    Card {
        clip: true
        Item {
            width: parent.width
            height: Math.max(bannerLeft.implicitHeight + 24, 90)

            Column {
                id: bannerLeft
                x: 12
                y: 12
                width: Math.max(160, parent.width - 140)
                spacing: 10
                Label {
                    width: parent.width
                    leftPadding: 0
                    text: I18n.tr("System and app controls can be configured to appear in both Control Centre and the menu bar.")
                }
                Button {
                    text: I18n.tr("Add Controls…")
                    onClicked: if (page.ctx) page.ctx.push("controlcenter")
                }
            }

            Item {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 112
                opacity: 0.45

                Rectangle {
                    x: -10
                    y: 0
                    width: parent.width + 10
                    height: 12
                    color: Theme.colors.track
                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 5
                        Repeater {
                            model: 6
                            delegate: Rectangle {
                                width: 4; height: 4; radius: 2
                                color: Theme.colors.text3
                            }
                        }
                    }
                }
                Item {
                    x: 10
                    y: 18
                    width: 92
                    height: 66
                    Rectangle {
                        x: 0; y: 0; width: 44; height: 18; radius: 9
                        color: Theme.colors.ctrl
                        Rectangle { x: 4; y: 4; width: 10; height: 10; radius: 5; color: Theme.colors.text3 }
                    }
                    Rectangle {
                        x: 48; y: 0; width: 44; height: 40; radius: 9
                        color: Theme.colors.ctrl
                        Rectangle { x: 6; y: 6; width: 12; height: 12; radius: 4; color: Theme.colors.text3 }
                    }
                    Rectangle {
                        x: 0; y: 22; width: 20; height: 18; radius: 9
                        color: Theme.colors.ctrl
                    }
                    Rectangle {
                        x: 24; y: 22; width: 20; height: 18; radius: 9
                        color: Theme.colors.ctrl
                    }
                    Rectangle {
                        x: 0; y: 44; width: 44; height: 18; radius: 9
                        color: Theme.colors.ctrl
                        Rectangle { x: 4; y: 4; width: 10; height: 10; radius: 5; color: Theme.colors.text3 }
                    }
                    Rectangle {
                        x: 48; y: 44; width: 20; height: 18; radius: 9
                        color: Theme.colors.ctrl
                    }
                    Rectangle {
                        x: 72; y: 44; width: 20; height: 18; radius: 9
                        color: Theme.colors.ctrl
                    }
                }
            }
        }
    }

    Card {
        CheckField {
            title: I18n.tr("Clock")
            checkable: false
            wg: "calendar"
            c1: page.tintGrey
            c2: page.tintGrey
            Button {
                text: I18n.tr("Clock Options…")
                onClicked: clockSheet.open()
            }
        }
        CheckField {
            title: I18n.tr("Spotlight")
            wg: "search"
            c1: page.tintBlue
            c2: page.tintBlue
            checked: ctx.bar ? ctx.bar.showSearch : true
            onToggled: v => { if (ctx.bar) ctx.setBar("showSearch", v); }
        }
        CheckField {
            title: I18n.tr("Wi-Fi")
            wg: "wifi"
            c1: page.tintBlue
            c2: page.tintBlue
            checked: ctx.bar ? ctx.bar.barWidgetEnabled("wifi") : true
            onToggled: v => { if (ctx.bar) ctx.bar.setBarWidget("wifi", v); }
        }
        CheckField {
            title: I18n.tr("Bluetooth")
            wg: "bluetooth"
            c1: page.tintBlue
            c2: page.tintBlue
            checked: ctx.bar ? ctx.bar.barWidgetEnabled("bluetooth") : true
            onToggled: v => { if (ctx.bar) ctx.bar.setBarWidget("bluetooth", v); }
        }
        CheckField {
            title: I18n.tr("Battery")
            subtitle: page.hasBattery ? "" : I18n.tr("No battery detected")
            wg: "battery"
            c1: page.tintGreen
            c2: page.tintGreen
            checkEnabled: page.hasBattery
            checked: page.hasBattery && (ctx.bar ? ctx.bar.showBatteryPercent : true)
            onToggled: v => { if (ctx.bar) ctx.setBar("showBatteryPercent", v); }
            Button {
                text: I18n.tr("Battery Options…")
                onClicked: batterySheet.open()
            }
        }
        CheckField {
            title: I18n.tr("Focus")
            wg: "moon"
            c1: page.tintPurple
            c2: page.tintPurple
            checked: page.ccHas("focus")
            onToggled: v => page.setCcControl("focus", v)
            Label {
                width: implicitWidth
                text: I18n.tr("Control Centre")
            }
        }
        CheckField {
            title: I18n.tr("Display")
            wg: "sun"
            c1: page.tintBlue
            c2: page.tintBlue
            checked: page.ccHas("display")
            onToggled: v => page.setCcControl("display", v)
            Label {
                width: implicitWidth
                text: I18n.tr("Control Centre")
            }
        }
        CheckField {
            title: I18n.tr("Sound")
            wg: "speaker"
            c1: page.tintRed
            c2: page.tintRed
            checked: ctx.bar ? ctx.bar.barWidgetEnabled("volume") : true
            onToggled: v => { if (ctx.bar) ctx.bar.setBarWidget("volume", v); }
        }
        Repeater {
            model: [
                { id: "nowplaying", title: I18n.tr("Now Playing"), wg: "note", tint: page.tintRed },
                { id: "darkmode", title: I18n.tr("Dark Mode"), wg: "contrast", tint: page.tintGrey },
                { id: "nightshift", title: I18n.tr("Night Shift"), wg: "nightshift", tint: page.tintOrange },
                { id: "keepawake", title: I18n.tr("Keep Awake"), wg: "coffee", tint: page.tintOrange },
                { id: "gaming", title: I18n.tr("Game Mode"), wg: "gamepad", tint: page.tintPurple },
                { id: "record", title: I18n.tr("Screen Recording"), wg: "record", tint: page.tintRed }
            ]
            delegate: CheckField {
                required property var modelData
                title: modelData.title
                wg: modelData.wg
                c1: modelData.tint
                c2: modelData.tint
                checked: page.ccHas(modelData.id)
                onToggled: v => page.setCcControl(modelData.id, v)
                Label {
                    width: implicitWidth
                    text: I18n.tr("Control Centre")
                }
            }
        }
    }

    Section {
        title: I18n.tr("Menu Bar Items")

        Repeater {
            model: [
                { id: "systemMenu", title: I18n.tr("System menu") },
                { id: "appMenus", title: I18n.tr("Application menu") },
                { id: "workspaces", title: I18n.tr("Workspace switcher") }
            ]
            delegate: Field {
                required property var modelData
                title: modelData.title
                Toggle {
                    checked: ctx.bar ? ctx.bar.barWidgetEnabled(modelData.id) : true
                    onToggled: v => { if (ctx.bar) ctx.bar.setBarWidget(modelData.id, v); }
                }
            }
        }
        // bar.workspacesPosition: macOS puts nothing between the app name and its menus, so the
        // switcher defaults to the status area, before the tray.
        Field {
            id: wsPosField
            readonly property var positions: ["status", "clock", "left", "app"]
            title: I18n.tr("Workspace switcher position")
            subtitle: I18n.tr("Where the workspace switcher sits in the menu bar.")
            enabled: !ctx.bar || ctx.bar.barWidgetEnabled("workspaces")
            SPopUp {
                label: I18n.tr("Workspace switcher position")
                model: [I18n.tr("Before the menu bar icons"), I18n.tr("Next to the clock"),
                        I18n.tr("Before the app name"), I18n.tr("After the app name")]
                current: Math.max(0, wsPosField.positions.indexOf(ctx.bar ? ctx.bar.workspacesPosition : "status"))
                onActivated: i => ctx.setBar("workspacesPosition", wsPosField.positions[i])
            }
        }
        Field {
            title: I18n.tr("System tray")
            Toggle {
                checked: ctx.bar ? ctx.bar.showTray : true
                onToggled: v => { if (ctx.bar) ctx.setBar("showTray", v); }
            }
        }
        // Tray icon style source (Mac/components/TrayMonoIcon.qml).
        Field {
            visible: ctx.bar ? ctx.bar.showTray : true
            title: I18n.tr("Tray icons")
            subtitle: I18n.tr("WacOS draws every tray icon in the menu bar's text colour, keeping its inner detail, like macOS.")
            SPopUp {
                label: I18n.tr("Tray icons")
                model: [I18n.tr("Lerp (app colours)"), I18n.tr("WacOS (monochrome)")]
                current: ctx.bar && ctx.bar.trayIconStyle === "wacos" ? 1 : 0
                onActivated: i => ctx.setBar("trayIconStyle", i === 1 ? "wacos" : "lerp")
            }
        }
        Repeater {
            model: [
                { id: "keyboard", title: I18n.tr("Keyboard layout") },
                { id: "notifications", title: I18n.tr("Notifications") },
                { id: "privacy", title: I18n.tr("Privacy indicators") },
                { id: "controlCenter", title: I18n.tr("Control Centre") }
            ]
            delegate: Field {
                required property var modelData
                title: modelData.title
                Toggle {
                    checked: ctx.bar ? ctx.bar.barWidgetEnabled(modelData.id) : true
                    onToggled: v => { if (ctx.bar) ctx.bar.setBarWidget(modelData.id, v); }
                }
            }
        }
    }

    Section {
        title: I18n.tr("Size & Scaling")

        Field {
            title: I18n.tr("Menu Bar size")
            subtitle: I18n.tr("Scales the bar, its widgets, the menus and Control Centre")
            Slider {
                from: 18
                to: 48
                stepSize: 1
                value: ctx.bar ? ctx.bar.barHeight : 28
                label: I18n.tr("Menu Bar size")
                leftLabel: I18n.tr("Compact")
                rightLabel: I18n.tr("Large")
                resetValue: 28
                onMoved: v => { if (ctx.bar) ctx.setBar("barHeight", Math.round(v)); }
            }
        }
        Field {
            title: I18n.tr("Automatic scaling")
            subtitle: I18n.tr("Shrinks the menu bar, Spotlight, Control Centre and Settings on screens smaller than 1024\u00d7600")
            Toggle {
                checked: ctx.bar ? ctx.bar.uiScaleAuto : true
                onToggled: v => { if (ctx.bar) ctx.setBar("uiScaleAuto", v); }
            }
        }
        Field {
            title: I18n.tr("UI scale")
            subtitle: I18n.tr("Your multiplier, applied after automatic scaling")
            // Applied on release so dragging does not resize this window under the pointer.
            Slider {
                id: scaleSlider
                property real pend: 1
                from: 0.5
                to: 1.25
                stepSize: 0.05
                resetValue: 1.0
                value: pressed ? pend : (ctx.bar ? ctx.bar.uiScaleManual : 1)
                label: I18n.tr("UI scale")
                leftLabel: I18n.tr("Smaller")
                rightLabel: I18n.tr("Larger")
                onPressedChanged: if (pressed) pend = Math.max(from, Math.min(to, ctx.bar ? ctx.bar.uiScaleManual : 1))
                onMoved: v => {
                    var r = Math.round(v * 100) / 100;
                    pend = r;
                    if (!pressed && ctx.bar) ctx.setBar("uiScaleManual", r);
                }
                onReleased: { if (ctx.bar) ctx.setBar("uiScaleManual", Math.round(pend * 100) / 100); }
            }
        }
    }

    Label {
        visible: page.placementCount > 0
        header: true
        topPadding: 14
        text: I18n.tr("Plugin bar widgets")
    }
    StatusRow {
        visible: placementWaiter.pending && page.placementCount === 0
        busy: true
        title: I18n.tr("Reading plugin bar widgets…")
        subtitle: I18n.tr("Waiting for the shell's placement list.")
    }
    StatusRow {
        visible: placementWaiter.failed
        variant: "warning"
        title: I18n.tr("Could not read plugin bar widgets")
        subtitle: I18n.tr("The shell did not answer its placement query. Plugin widget placement is unchanged.")
        Button { text: I18n.tr("Retry"); onClicked: page.readPlacements() }
    }
    Card {
        visible: page.placementCount > 0
        Repeater {
            model: ctx.bar ? ctx.bar.barPluginWidgets : []
            delegate: Field {
                required property var modelData
                readonly property var place: ctx.bar ? ctx.bar.barPluginPlacement(modelData.id) : null
                title: modelData.name
                subtitle: I18n.tr("Show this plugin in the left, centre or right part of the menu bar")
                Segmented {
                    model: [I18n.tr("Left"), I18n.tr("Centre"), I18n.tr("Right")]
                    segWidth: 68
                    current: !place ? 2 : (place.section === "left" ? 0 : (place.section.indexOf("center") === 0 ? 1 : 2))
                    Accessible.name: I18n.tr("Menu bar placement for ") + modelData.name
                    onPicked: i => {
                        if (!ctx.bar) return;
                        ctx.bar.setBarPluginPlacement(modelData.id, i === 0 ? "left" : (i === 1 ? "center" : "right"), place ? place.index : 0);
                    }
                }
            }
        }
    }

    Section {
        title: I18n.tr("Clipboard")

        Field {
            title: I18n.tr("Keep clipboard history")
            subtitle: I18n.tr("Spotlight \u2192 Clipboard (needs wl-clipboard and cliphist). Turn off to stop recording what you copy")
            Toggle {
                checked: ctx.bar ? ctx.bar.clipHistory : true
                onToggled: v => { if (ctx.bar) ctx.setBar("clipHistory", v); }
            }
        }
        Field {
            title: I18n.tr("Paste after choosing")
            subtitle: I18n.tr("Insert the chosen clipboard entry or emoji into the focused app (Shift+Return only copies)")
            Toggle {
                checked: ctx.bar ? ctx.bar.clipAutoPaste : true
                onToggled: v => { if (ctx.bar) ctx.setBar("clipAutoPaste", v); }
            }
        }
    }

    Section {
        title: I18n.tr("Screenshots")
        footer: I18n.tr("Bind the Print key:  bind = , Print, exec, qs -c Lerp ipc call screenshot region.  Choose\u2026 needs zenity, kdialog or yad; otherwise type the path. Screenshots need grim.")

        Field {
            title: I18n.tr("Save to a folder")
            subtitle: I18n.tr("Press Print to select an area. Turn off to only copy it to the clipboard")
            Toggle {
                checked: ctx.bar ? ctx.bar.screenshotSave : true
                onToggled: v => { if (ctx.bar) ctx.setBar("screenshotSave", v); }
            }
        }
        Field {
            title: I18n.tr("Save location")
            subtitle: I18n.tr("Leave empty to save on the Desktop")
            Row {
                spacing: 8
                TextField {
                    id: shotDirInput
                    width: 190
                    placeholder: "~/Pictures/Screenshots"
                    text: ctx.bar ? ctx.bar.screenshotDir : ""
                    onEditingFinished: { if (ctx.bar) ctx.setBar("screenshotDir", text); }
                    Connections {
                        target: ctx.bar
                        function onScreenshotDirChanged() {
                            if (ctx.bar && shotDirInput.text !== ctx.bar.screenshotDir)
                                shotDirInput.text = ctx.bar.screenshotDir;
                        }
                    }
                }
                Button {
                    text: I18n.tr("Choose\u2026")
                    onClicked: if (page.ctx) page.ctx.pickFile(I18n.tr("Screenshot folder"), "directory", function(d) {
                        if (d !== "" && page.ctx) page.ctx.setBar("screenshotDir", d);
                    })
                }
            }
        }
        Field {
            title: I18n.tr("Quick folders")
            SPopUp {
                property var dirs: ["~/Pictures/Screenshots", "~/Pictures", "~/Desktop", "~/Downloads"]
                model: ["Screenshots", "Pictures", "Desktop", "Downloads"]
                current: {
                    var d = ctx.bar ? ctx.bar.screenshotDir.replace(/\/+$/, "") : "";
                    return Math.max(0, dirs.indexOf(d === "" ? "~/Desktop" : d));
                }
                onActivated: i => { if (ctx.bar) ctx.setBar("screenshotDir", dirs[i]); }
            }
        }
        Field {
            title: I18n.tr("Copy to clipboard")
            Toggle {
                checked: ctx.bar ? ctx.bar.screenshotClipboard : true
                onToggled: v => { if (ctx.bar) ctx.setBar("screenshotClipboard", v); }
            }
        }
        Field {
            title: I18n.tr("Show a notification")
            Toggle {
                checked: ctx.bar ? ctx.bar.screenshotNotify : true
                onToggled: v => { if (ctx.bar) ctx.setBar("screenshotNotify", v); }
            }
        }
    }

    Section {
        title: I18n.tr("Screen Recording")

        Field {
            title: I18n.tr("Record audio")
            subtitle: I18n.tr("Capture the default audio source with wf-recorder. Needs PipeWire and an audio-capable wf-recorder.")
            Toggle {
                checked: ctx.bar ? ctx.bar.recordAudio === true : false
                onToggled: v => { if (ctx.bar) ctx.setBar("recordAudio", v); }
            }
        }
        Field {
            title: I18n.tr("Save location")
            subtitle: I18n.tr("Leave empty for the Videos folder. ~ expands to your home folder.")
            Row {
                spacing: 8
                TextField {
                    id: recDirInput
                    width: 190
                    placeholder: "~/Videos"
                    text: ctx.bar ? (ctx.bar.recordDir || "") : ""
                    onEditingFinished: { if (ctx.bar) ctx.setBar("recordDir", text); }
                    Connections {
                        target: ctx.bar
                        function onRecordDirChanged() {
                            if (ctx.bar && recDirInput.text !== (ctx.bar.recordDir || ""))
                                recDirInput.text = ctx.bar.recordDir || "";
                        }
                    }
                }
                Button {
                    text: I18n.tr("Choose\u2026")
                    onClicked: if (page.ctx) page.ctx.pickFile(I18n.tr("Recording folder"), "directory", function(d) {
                        if (d !== "" && page.ctx) page.ctx.setBar("recordDir", d);
                    })
                }
            }
        }
        Field {
            title: I18n.tr("Record every display")
            subtitle: I18n.tr("Off records the focused display. On records each display to its own file.")
            Toggle {
                checked: ctx.bar ? ctx.bar.recordAllOutputs === true : false
                onToggled: v => { if (ctx.bar) ctx.setBar("recordAllOutputs", v); }
            }
        }
    }

    Sheet {
        id: clockSheet
        title: I18n.tr("Clock Options")
        primaryText: I18n.tr("Done")

        Card {
            Field {
                title: I18n.tr("Show Clock in menu bar")
                subtitle: ctx.bar && ctx.bar.pluginsAvailable ? "" : I18n.tr("Requires the running desktop shell")
                Toggle {
                    enabled: ctx.bar && ctx.bar.pluginsAvailable
                    checked: ctx.bar ? ctx.bar.pluginEnabled("lerp.clock") : false
                    onToggled: v => { if (ctx.bar) ctx.bar.setPluginEnabled("lerp.clock", v); }
                }
            }
            // Open date/time highlight source (lerp.clock BarWidget).
            Field {
                title: I18n.tr("Open clock highlight")
                subtitle: I18n.tr("How the date and time look while Notification Centre or the calendar is open.")
                SPopUp {
                    label: I18n.tr("Open clock highlight")
                    model: [I18n.tr("Lerp (accent)"), I18n.tr("WacOS (glass)")]
                    current: ctx.bar && ctx.bar.clockHighlightStyle === "wacos" ? 1 : 0
                    onActivated: i => ctx.setBar("clockHighlightStyle", i === 1 ? "wacos" : "lerp")
                }
            }
            Field {
                title: I18n.tr("24-hour clock")
                Toggle {
                    checked: ctx.bar ? ctx.bar.use24h : true
                    onToggled: v => { if (ctx.bar) ctx.setBar("use24h", v); }
                }
            }
            Field {
                title: I18n.tr("Show date")
                Toggle {
                    checked: ctx.bar ? ctx.bar.showDate : true
                    onToggled: v => { if (ctx.bar) ctx.setBar("showDate", v); }
                }
            }
            Field {
                title: I18n.tr("Show seconds")
                Toggle {
                    checked: ctx.bar ? ctx.bar.showSeconds : false
                    onToggled: v => { if (ctx.bar) ctx.setBar("showSeconds", v); }
                }
            }
            Field {
                title: I18n.tr("Week starts on Monday")
                Toggle {
                    checked: ctx.bar ? ctx.bar.weekStartsMonday : false
                    onToggled: v => { if (ctx.bar) ctx.setBar("weekStartsMonday", v); }
                }
            }
        }
    }

    Sheet {
        id: batterySheet
        title: I18n.tr("Battery Options")
        primaryText: I18n.tr("Done")

        Card {
            Field {
                title: I18n.tr("Show Percentage")
                subtitle: page.hasBattery ? I18n.tr("Show the charge percentage beside the battery icon in the menu bar")
                                          : I18n.tr("No battery was found on this computer.")
                Toggle {
                    enabled: page.hasBattery
                    checked: ctx.bar ? ctx.bar.showBatteryPercent : true
                    onToggled: v => { if (ctx.bar) ctx.setBar("showBatteryPercent", v); }
                }
            }
        }
    }
}
