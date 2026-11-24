import QtQuick
import Quickshell.Io
import UI
import "../.."
import LerpCore
import LerpCore.I18n

PageBase {
    id: page
    title: I18n.tr("Keyboard")
    description: I18n.tr("Key repeat, input sources, modifier keys and shortcuts.")
    helpLabel: I18n.tr("Keyboard Help")
    helpUrl: "https://wiki.hypr.land/Configuring/Variables/#input"
    footerRight: [
        Button {
            text: I18n.tr("Set Up Bluetooth Keyboard…")
            onClicked: if (page.ctx) page.ctx.push("bluetooth")
        }
    ]

    readonly property string inputScript: Paths.asset("input-ctl.sh")
    readonly property string shortcutsScript: Paths.asset("keyboard-shortcuts.sh")

    property bool kbdBacklightAvailable: false
    property int kbdBrightness: 0
    property bool kbNav: true
    property string kbLayoutRaw: "us"
    property string kbOptionsRaw: ""
    property string actionError: ""

    property var allShortcuts: []
    property string selectedCategory: "Dock"
    property string shortcutConflict: ""
    property bool anyRecording: false
    property bool addingCustom: false
    property string newShortcutTitle: ""
    property string newShortcutCommand: ""
    property string newShortcutChord: ""
    readonly property var shortcutCategories: [
        { id: "Dock",            wg: "dock",          accentIcon: false },
        { id: "Display",         wg: "sun",           accentIcon: true },
        { id: "Workspaces",      wg: "layers",        accentIcon: false },
        { id: "Windows",         wg: "overlap",       accentIcon: false },
        { id: "Keyboard",        wg: "keyboard",      accentIcon: false },
        { id: "Input Sources",   wg: "globe",         accentIcon: false },
        { id: "Screenshots",     wg: "camera",        accentIcon: false },
        { id: "Spotlight",       wg: "search",        accentIcon: false },
        { id: "Accessibility",   wg: "accessibility", accentIcon: true },
        { id: "App Shortcuts",   wg: "appstore",      accentIcon: true },
        { id: "Modifier Keys",   wg: "gear",          accentIcon: false }
    ]

    property var availableLayouts: []
    property var editLayouts: []
    property int addLayoutIdx: 0

    readonly property var capsCodes: ["", "caps:escape", "caps:ctrl_modifier", "caps:swapescape", "caps:none"]
    readonly property var capsLabels: [
        I18n.tr("Caps Lock"), I18n.tr("Escape"), I18n.tr("Control"),
        I18n.tr("Swap with Escape"), I18n.tr("No Action")
    ]
    readonly property var composeCodes: ["", "compose:ralt", "compose:rctrl", "compose:menu", "compose:rwin"]
    readonly property var composeLabels: [
        I18n.tr("None"), I18n.tr("Right Alt"), I18n.tr("Right Control"),
        I18n.tr("Menu"), I18n.tr("Right Super")
    ]
    readonly property var grpCodes: ["grp:alt_shift_toggle", "grp:ctrl_shift_toggle", "grp:caps_toggle", "grp:toggle", ""]
    readonly property var grpLabels: [
        I18n.tr("Alt + Shift"), I18n.tr("Ctrl + Shift"), I18n.tr("Caps Lock"),
        I18n.tr("Right Alt"), I18n.tr("None")
    ]
    property int editCapsIdx: 0
    property int editComposeIdx: 0
    property int editGrpIdx: 0

    readonly property var layoutNameMap: ({
        "us": "US", "gb": "British", "ara": "Arabic", "es": "Spanish",
        "fr": "French", "de": "German", "ru": "Russian", "it": "Italian",
        "pt": "Portuguese", "jp": "Japanese", "kr": "Korean", "cn": "Chinese",
        "pl": "Polish", "nl": "Dutch", "se": "Swedish", "no": "Norwegian",
        "dk": "Danish", "fi": "Finnish", "tr": "Turkish", "ua": "Ukrainian",
        "il": "Hebrew", "gr": "Greek", "br": "Brazilian", "latam": "Latin American",
        "ch": "Swiss", "ca": "Canadian", "in": "Indian"
    })

    function friendlyLayout(code) {
        var c = String(code || "").trim();
        if (c === "") return "";
        if (page.layoutNameMap[c]) return page.layoutNameMap[c];
        for (var i = 0; i < page.availableLayouts.length; i++) {
            if (page.availableLayouts[i].code === c) return page.availableLayouts[i].name;
        }
        return c.toUpperCase();
    }

    readonly property string layoutSummary: {
        var raw = page.kbLayoutRaw;
        if ((!raw || raw === "") && page.ctx && page.ctx.bar && page.ctx.bar.keyboardLayout)
            raw = page.ctx.bar.keyboardLayout;
        var parts = String(raw || "us").split(",").map(function (s) { return s.trim(); }).filter(Boolean);
        if (parts.length === 0) return "US";
        var names = [];
        for (var i = 0; i < parts.length; i++) names.push(page.friendlyLayout(parts[i]));
        if (names.length <= 2) return names.join(", ");
        return names[0] + ", " + names[1] + " " + I18n.tr("and") + " " + (names.length - 2) + " "
               + (names.length - 2 === 1 ? I18n.tr("other") : I18n.tr("others"));
    }

    readonly property string modifierSummary: {
        var opts = String(page.kbOptionsRaw || "").split(",").map(function (s) { return s.trim(); }).filter(Boolean);
        var desc = [];
        for (var i = 0; i < opts.length; i++) {
            var ci = page.capsCodes.indexOf(opts[i]);
            if (ci > 0) desc.push(I18n.tr("Caps Lock") + ": " + page.capsLabels[ci]);
            var mi = page.composeCodes.indexOf(opts[i]);
            if (mi > 0) desc.push(I18n.tr("Compose") + ": " + page.composeLabels[mi]);
        }
        return desc.length > 0 ? desc.join(" · ") : I18n.tr("Default Caps Lock and Compose mapping");
    }

    function matchesCategory(item, cat) {
        return item.category === cat || (cat === "Workspaces" && item.category === "Mission Control");
    }

    readonly property var filteredShortcuts: page.allShortcuts.filter(item => page.matchesCategory(item, page.selectedCategory))

    function categoryCount(cat) {
        var n = 0;
        for (var i = 0; i < page.allShortcuts.length; i++) {
            if (page.matchesCategory(page.allShortcuts[i], cat)) n++;
        }
        return n;
    }

    function findConflict(chord, ignoreId) {
        var target = String(chord || "").trim().toLowerCase();
        if (target === "") return "";
        for (var i = 0; i < page.allShortcuts.length; i++) {
            var it = page.allShortcuts[i];
            if (it.id === ignoreId || !it.enabled) continue;
            if (String(it.chord || "").trim().toLowerCase() === target) return it.title || it.action || it.id;
        }
        return "";
    }

    function runShortcutAction(args) {
        if (shortcutsActionProc.running) return;
        shortcutsActionProc.command = ["sh", page.shortcutsScript].concat(args);
        shortcutsActionProc.running = true;
    }

    function updateShortcut(item, newChord, newEnabled) {
        if (!item || !item.id) return;
        var conflict = newEnabled ? page.findConflict(newChord, item.id) : "";
        page.shortcutConflict = conflict !== ""
            ? I18n.tr("Also assigned to") + " \"" + conflict + "\" — " + I18n.tr("the newer bind takes precedence.")
            : "";
        page.runShortcutAction(["set", String(item.id), String(newChord || ""), newEnabled ? "true" : "false"]);
    }

    function addCustomShortcut() {
        var t = String(page.newShortcutTitle || "").trim();
        var cmd = String(page.newShortcutCommand || "").trim();
        var ch = String(page.newShortcutChord || "").trim();
        if (t === "" || cmd === "") return;
        var conflict = page.findConflict(ch, "");
        page.shortcutConflict = conflict !== ""
            ? I18n.tr("Also assigned to") + " \"" + conflict + "\"."
            : "";
        page.addingCustom = false;
        page.newShortcutTitle = "";
        page.newShortcutCommand = "";
        page.newShortcutChord = "";
        page.selectedCategory = "App Shortcuts";
        page.runShortcutAction(["add", t, ch, cmd]);
    }

    function removeCustomShortcut(item) {
        if (!item || !item.id) return;
        page.shortcutConflict = "";
        page.runShortcutAction(["remove", String(item.id)]);
    }

    function restoreDefaultShortcuts() {
        page.shortcutConflict = "";
        page.runShortcutAction(["restore"]);
    }

    readonly property var availableLayoutLabels: {
        var out = [];
        for (var i = 0; i < page.availableLayouts.length; i++) {
            var it = page.availableLayouts[i];
            out.push(it.name + " (" + it.code + ")");
        }
        return out.length > 0 ? out : ["English (US) (us)"];
    }

    function refreshStatus() {
        if (!statusProc.running) statusProc.running = true;
    }

    function setKbdBrightness(pct) {
        page.kbdBrightness = pct;
        kbdBrightProc.command = ["sh", page.inputScript, "kbd-backlight", String(pct)];
        kbdBrightProc.running = true;
    }

    function setKbNav(on) {
        page.kbNav = on;
        kbNavProc.command = ["sh", page.inputScript, "set-kbnav", on ? "true" : "false"];
        kbNavProc.running = true;
    }

    function syncModifierIndices() {
        var opts = String(page.kbOptionsRaw || "").split(",").map(function (s) { return s.trim(); }).filter(Boolean);
        var ci = 0, mi = 0, gi = 4;
        for (var i = 0; i < opts.length; i++) {
            var c = page.capsCodes.indexOf(opts[i]);
            if (c > 0) ci = c;
            var m = page.composeCodes.indexOf(opts[i]);
            if (m > 0) mi = m;
            var g = page.grpCodes.indexOf(opts[i]);
            if (g >= 0 && page.grpCodes[g] !== "") gi = g;
        }
        page.editCapsIdx = ci;
        page.editComposeIdx = mi;
        page.editGrpIdx = gi;
    }

    function openShortcuts(initialCat) {
        page.shortcutConflict = "";
        page.addingCustom = false;
        page.anyRecording = false;
        if (initialCat && initialCat !== "") page.selectedCategory = initialCat;
        page.syncModifierIndices();
        if (!shortcutsProc.running) shortcutsProc.running = true;
        shortcutsSheet.open();
    }

    function openInputSources() {
        page.actionError = "";
        var parts = String(page.kbLayoutRaw || "us").split(",").map(function (s) { return s.trim(); }).filter(Boolean);
        page.editLayouts = parts.length > 0 ? parts : ["us"];
        page.addLayoutIdx = 0;
        if (page.availableLayouts.length === 0 && !layoutsProc.running) layoutsProc.running = true;
        inputSourcesSheet.open();
    }

    function addSelectedLayout() {
        if (page.availableLayouts.length === 0) return;
        var item = page.availableLayouts[page.addLayoutIdx];
        if (!item || !item.code) return;
        if (page.editLayouts.indexOf(item.code) >= 0) return;
        var next = page.editLayouts.slice();
        next.push(item.code);
        page.editLayouts = next;
    }

    function removeEditLayout(code) {
        if (page.editLayouts.length <= 1) return;
        page.editLayouts = page.editLayouts.filter(function (c) { return c !== code; });
    }

    function applyInputSources() {
        var joined = page.editLayouts.join(",");
        if (joined === "") return;
        page.kbLayoutRaw = joined;
        page.actionError = "";
        applyProc.command = ["sh", page.inputScript, "set-layout", joined];
        applyProc.running = true;
    }

    function openModifiers() {
        page.actionError = "";
        page.syncModifierIndices();
        modifiersSheet.open();
    }

    function applyModifiers() {
        var opts = String(page.kbOptionsRaw || "").split(",").map(function (s) { return s.trim(); }).filter(Boolean);
        var kept = [];
        for (var i = 0; i < opts.length; i++) {
            var o = opts[i];
            if (o.indexOf("caps:") === 0 || o.indexOf("compose:") === 0 || o.indexOf("grp:") === 0) continue;
            kept.push(o);
        }
        if (page.grpCodes[page.editGrpIdx] !== "") kept.push(page.grpCodes[page.editGrpIdx]);
        if (page.capsCodes[page.editCapsIdx] !== "") kept.push(page.capsCodes[page.editCapsIdx]);
        if (page.composeCodes[page.editComposeIdx] !== "") kept.push(page.composeCodes[page.editComposeIdx]);
        var joined = kept.join(",");
        page.kbOptionsRaw = joined;
        page.actionError = "";
        applyProc.command = ["sh", page.inputScript, "set-options", joined];
        applyProc.running = true;
    }

    Component.onCompleted: page.refreshStatus()

    Process {
        id: statusProc
        command: ["sh", page.inputScript, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var d = JSON.parse(String(text || "{}"));
                    if (d.kbdBacklight) {
                        page.kbdBacklightAvailable = d.kbdBacklight.available === true;
                        page.kbdBrightness = Number(d.kbdBacklight.percent) || 0;
                    }
                    if (d.kbLayout) page.kbLayoutRaw = String(d.kbLayout);
                    if (d.kbOptions !== undefined) page.kbOptionsRaw = String(d.kbOptions);
                    if (d.kbNav !== undefined) page.kbNav = d.kbNav === true;
                } catch (e) {}
            }
        }
    }

    Process {
        id: shortcutsProc
        command: ["sh", page.shortcutsScript, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var list = JSON.parse(String(text || "[]"));
                    if (Array.isArray(list)) page.allShortcuts = list;
                } catch (e) { page.allShortcuts = []; }
            }
        }
    }

    Process {
        id: shortcutsActionProc
        command: []
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var list = JSON.parse(String(text || "[]"));
                    if (Array.isArray(list)) page.allShortcuts = list;
                } catch (e) {}
            }
        }
    }

    Process {
        id: layoutsProc
        command: ["sh", page.inputScript, "layouts-list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var list = JSON.parse(String(text || "[]"));
                    if (Array.isArray(list)) page.availableLayouts = list;
                } catch (e) { page.availableLayouts = []; }
            }
        }
    }

    Process {
        id: kbdBrightProc
        command: []
    }

    Process {
        id: kbNavProc
        command: []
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
            if (code === 0) {
                page.actionError = "";
                page.refreshStatus();
            } else if (page.actionError === "") {
                page.actionError = I18n.tr("Could not apply keyboard option (Hyprland session required).");
            }
        }
    }

    Card {
        padding: 14

        Row {
            width: parent.width
            spacing: 24

            Column {
                width: Math.max(0, (parent.width - 24) / 2)
                spacing: 6

                Label {
                    text: I18n.tr("Key repeat rate")
                    secondary: false
                    leftPadding: 0
                    topPadding: 0
                    font.pixelSize: Theme.type.body
                }
                Slider {
                    width: parent.width
                    label: I18n.tr("Key repeat rate")
                    resetValue: 35
                    leftLabel: I18n.tr("Slow")
                    rightLabel: I18n.tr("Fast")
                    from: 10
                    to: 80
                    value: page.ctx && page.ctx.bar && page.ctx.bar.kbRepeatRate !== undefined ? page.ctx.bar.kbRepeatRate : 35
                    onMoved: v => { if (page.ctx) page.ctx.setBar("kbRepeatRate", Math.round(v)); }
                }
            }

            Column {
                width: Math.max(0, (parent.width - 24) / 2)
                spacing: 6

                Label {
                    text: I18n.tr("Delay until repeat")
                    secondary: false
                    leftPadding: 0
                    topPadding: 0
                    font.pixelSize: Theme.type.body
                }
                Slider {
                    width: parent.width
                    label: I18n.tr("Delay until repeat")
                    resetValue: 0.846
                    leftLabel: I18n.tr("Long")
                    rightLabel: I18n.tr("Short")
                    from: 0
                    to: 1
                    value: page.ctx && page.ctx.bar && page.ctx.bar.kbRepeatDelay !== undefined ? 1 - (page.ctx.bar.kbRepeatDelay - 150) / 650 : 0.6
                    onMoved: v => { if (page.ctx) page.ctx.setBar("kbRepeatDelay", Math.round(150 + (1 - v) * 650)); }
                }
            }
        }
    }

    Card {
        Field {
            visible: page.kbdBacklightAvailable
            title: I18n.tr("Keyboard brightness")
            Slider {
                label: I18n.tr("Keyboard brightness")
                from: 0
                to: 100
                stepSize: 5
                value: page.kbdBrightness
                onMoved: v => page.setKbdBrightness(Math.round(v))
            }
        }

        Field {
            title: I18n.tr("Keyboard navigation")
            subtitle: I18n.tr("Use keyboard navigation to move focus between controls. Press the Tab key to move focus forwards and Shift Tab to move focus backwards.")
            Toggle {
                checked: page.kbNav
                onToggled: v => page.setKbNav(v)
            }
        }

        Field {
            title: ""
            Button {
                text: I18n.tr("Keyboard Shortcuts…")
                onClicked: page.openShortcuts()
            }
        }
    }

    Section {
        title: I18n.tr("Text Input")

        Field {
            title: I18n.tr("Input Sources")
            Row {
                spacing: 10
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, 180)
                    wrapMode: Text.NoWrap
                    elide: Text.ElideRight
                    text: page.layoutSummary
                    secondary: true
                    leftPadding: 0
                    topPadding: 0
                    font.pixelSize: Theme.type.body
                }
                Button {
                    text: I18n.tr("Edit…")
                    onClicked: page.openInputSources()
                }
            }
        }

        Field {
            title: I18n.tr("Modifier Keys")
            subtitle: page.modifierSummary
            Button {
                text: I18n.tr("Modifier Keys…")
                onClicked: page.openModifiers()
            }
        }
    }

    Label {
        visible: page.actionError !== ""
        text: page.actionError
        color: Theme.colors.danger
        wrapMode: Text.WordWrap
    }

    Sheet {
        id: shortcutsSheet
        title: I18n.tr("Keyboard Shortcuts")
        fullBleed: true
        sheetWidth: 680
        sheetHeight: 492
        dismissible: !page.anyRecording

        readonly property bool isSpecialCategory: page.selectedCategory === "Input Sources"
            || page.selectedCategory === "Modifier Keys"

        Row {
            width: parent.width
            height: parent.height
            spacing: 0

            Rectangle {
                id: catSidebar
                width: 192
                height: parent.height
                color: Theme.dark ? Qt.rgba(0, 0, 0, 0.16) : Qt.rgba(0, 0, 0, 0.03)
                topLeftRadius: 24
                bottomLeftRadius: 24
                topRightRadius: 0
                bottomRightRadius: 0

                Column {
                    x: 10
                    y: 12
                    width: parent.width - 20
                    spacing: 2

                    Repeater {
                        model: page.shortcutCategories
                        delegate: NavRow {
                            required property var modelData
                            readonly property bool isSel: page.selectedCategory === modelData.id
                            width: parent.width
                            height: 29
                            textX: 32
                            label: I18n.tr(modelData.id)
                            badge: modelData.id === "App Shortcuts" && page.categoryCount("App Shortcuts") > 0
                                   ? String(page.categoryCount("App Shortcuts")) : ""
                            selected: isSel
                            active: true
                            onClicked: {
                                page.selectedCategory = modelData.id;
                                page.addingCustom = false;
                                page.shortcutConflict = "";
                            }
                            WGlyph {
                                width: 15
                                height: 15
                                kind: modelData.wg
                                color: isSel
                                    ? Theme.colors.selectedText
                                    : (modelData.accentIcon ? Theme.accent : Theme.colors.text2)
                            }
                        }
                    }
                }
            }

            Rectangle {
                width: 1
                height: parent.height
                color: Theme.colors.sep
            }

            Item {
                width: Math.max(0, parent.width - catSidebar.width - 1)
                height: parent.height

                ScrollArea {
                    id: shortcutScroll
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: shortcutFooter.top
                    contentWidth: shortcutScroll.width
                    contentHeight: rightCol.implicitHeight + 36

                    Column {
                        id: rightCol
                        x: 18
                        y: 18
                        width: Math.max(0, shortcutScroll.width - 36)
                        spacing: 10

                        Card {
                            visible: !shortcutsSheet.isSpecialCategory
                            width: parent.width

                            Item {
                                width: parent.width
                                height: helperLbl.implicitHeight + 20
                                Label {
                                    id: helperLbl
                                    x: 12
                                    y: 10
                                    width: parent.width - 24
                                    text: I18n.tr("To change a shortcut, click the key combination, then type the new keys.")
                                    secondary: true
                                    font.pixelSize: Theme.type.footnote
                                    wrapMode: Text.WordWrap
                                    leftPadding: 0
                                    topPadding: 0
                                }
                            }

                            Repeater {
                                model: page.filteredShortcuts
                                delegate: Item {
                                    id: scRow
                                    required property var modelData
                                    width: parent.width
                                    height: modelData.custom && modelData.command !== "" ? 42 : 31

                                    Divider {
                                        x: 12
                                        width: parent.width - 24
                                    }

                                    Checkbox {
                                        x: 12
                                        anchors.verticalCenter: parent.verticalCenter
                                        checked: modelData.enabled !== false
                                        description: I18n.tr("Enable shortcut") + " " + (modelData.title || "")
                                        onToggled: v => page.updateShortcut(modelData, modelData.chord, v)
                                    }

                                    Column {
                                        x: 34
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: Math.max(0, rightControls.x - x - 10)
                                        spacing: 1
                                        Label {
                                            width: parent.width
                                            text: I18n.tr(modelData.title || modelData.action || "")
                                            color: modelData.enabled !== false ? Theme.colors.text : Theme.colors.text2
                                            font.pixelSize: Theme.type.body
                                            wrapMode: Text.NoWrap
                                            elide: Text.ElideRight
                                            leftPadding: 0
                                            topPadding: 0
                                        }
                                        Label {
                                            visible: modelData.custom && modelData.command !== ""
                                            width: parent.width
                                            text: modelData.command || ""
                                            secondary: true
                                            font.pixelSize: Theme.type.small
                                            wrapMode: Text.NoWrap
                                            elide: Text.ElideRight
                                            leftPadding: 0
                                            topPadding: 0
                                        }
                                    }

                                    Row {
                                        id: rightControls
                                        anchors.right: parent.right
                                        anchors.rightMargin: 10
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 4
                                        ShortcutRecorder {
                                            anchors.verticalCenter: parent.verticalCenter
                                            chord: modelData.chord || ""
                                            modified: modelData.modified === true
                                            enabled: modelData.enabled !== false
                                            minimal: true
                                            label: modelData.title || I18n.tr("Shortcut")
                                            onRecordingChangedByUser: active => page.anyRecording = active
                                            onChordRecorded: ch => page.updateShortcut(modelData, ch, ch !== "")
                                        }
                                        Button {
                                            visible: !modelData.custom && modelData.modified === true
                                            anchors.verticalCenter: parent.verticalCenter
                                            size: "small"
                                            text: I18n.tr("Reset")
                                            onClicked: page.updateShortcut(modelData, modelData.defaultChord, true)
                                        }
                                        Button {
                                            visible: modelData.custom === true
                                            anchors.verticalCenter: parent.verticalCenter
                                            size: "small"
                                            variant: "destructive"
                                            text: "\u2212"
                                            description: I18n.tr("Remove custom shortcut")
                                            onClicked: page.removeCustomShortcut(modelData)
                                        }
                                    }
                                }
                            }

                            Item {
                                visible: page.selectedCategory === "App Shortcuts" && page.filteredShortcuts.length === 0 && !page.addingCustom
                                width: parent.width
                                height: 36
                                Divider { x: 12; width: parent.width - 24 }
                                Label {
                                    x: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: I18n.tr("All Applications — no custom shortcuts yet")
                                    secondary: true
                                    font.pixelSize: Theme.type.body
                                    leftPadding: 0
                                    topPadding: 0
                                }
                            }

                            Item {
                                visible: page.selectedCategory === "App Shortcuts"
                                width: parent.width
                                height: 32
                                Divider { width: parent.width }
                                Row {
                                    x: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 4
                                    Button {
                                        size: "small"
                                        variant: "ghost"
                                        text: page.addingCustom ? I18n.tr("Cancel") : "+"
                                        description: I18n.tr("Add custom shortcut")
                                        onClicked: page.addingCustom = !page.addingCustom
                                    }
                                }
                            }
                        }

                        Card {
                            visible: page.selectedCategory === "App Shortcuts" && page.addingCustom
                            width: parent.width
                            Field {
                                title: I18n.tr("Menu title")
                                TextField {
                                    width: 220
                                    placeholder: I18n.tr("e.g. Launch Editor")
                                    text: page.newShortcutTitle
                                    onTextChanged: page.newShortcutTitle = text
                                }
                            }
                            Field {
                                title: I18n.tr("Command")
                                TextField {
                                    width: 220
                                    placeholder: I18n.tr("e.g. kitty -e nvim")
                                    text: page.newShortcutCommand
                                    onTextChanged: page.newShortcutCommand = text
                                }
                            }
                            Field {
                                title: I18n.tr("Keyboard shortcut")
                                Row {
                                    spacing: 8
                                    ShortcutRecorder {
                                        anchors.verticalCenter: parent.verticalCenter
                                        chord: page.newShortcutChord
                                        minimal: false
                                        label: I18n.tr("New shortcut")
                                        onRecordingChangedByUser: active => page.anyRecording = active
                                        onChordRecorded: ch => page.newShortcutChord = ch
                                    }
                                    Button {
                                        anchors.verticalCenter: parent.verticalCenter
                                        variant: "primary"
                                        text: I18n.tr("Add")
                                        enabled: page.newShortcutTitle.trim() !== "" && page.newShortcutCommand.trim() !== ""
                                        onClicked: page.addCustomShortcut()
                                    }
                                }
                            }
                        }

                        Card {
                            visible: page.selectedCategory === "Input Sources"
                            width: parent.width
                            Item {
                                width: parent.width
                                height: 34
                                Label {
                                    x: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 24
                                    text: I18n.tr("Choose the shortcut used to switch between active keyboard layouts.")
                                    secondary: true
                                    font.pixelSize: Theme.type.footnote
                                    wrapMode: Text.WordWrap
                                    leftPadding: 0
                                    topPadding: 0
                                }
                            }
                            Field {
                                title: I18n.tr("Select next source in Input menu")
                                SPopUp {
                                    model: page.grpLabels
                                    current: page.editGrpIdx
                                    onActivated: i => { page.editGrpIdx = i; page.applyModifiers(); }
                                }
                            }
                        }

                        Card {
                            visible: page.selectedCategory === "Modifier Keys"
                            width: parent.width
                            Item {
                                width: parent.width
                                height: modHelp.implicitHeight + 20
                                Label {
                                    id: modHelp
                                    x: 12
                                    y: 10
                                    width: parent.width - 24
                                    text: I18n.tr("For each modifier key listed below, choose the action you want it to perform from the pop-up menu.")
                                    secondary: true
                                    font.pixelSize: Theme.type.footnote
                                    wrapMode: Text.WordWrap
                                    leftPadding: 0
                                    topPadding: 0
                                }
                            }
                            Field {
                                title: I18n.tr("Caps Lock (\u21EA) key")
                                SPopUp {
                                    model: page.capsLabels
                                    current: page.editCapsIdx
                                    onActivated: i => { page.editCapsIdx = i; page.applyModifiers(); }
                                }
                            }
                            Field {
                                title: I18n.tr("Compose key")
                                SPopUp {
                                    model: page.composeLabels
                                    current: page.editComposeIdx
                                    onActivated: i => { page.editComposeIdx = i; page.applyModifiers(); }
                                }
                            }
                            Field {
                                title: I18n.tr("Switch input source")
                                SPopUp {
                                    model: page.grpLabels
                                    current: page.editGrpIdx
                                    onActivated: i => { page.editGrpIdx = i; page.applyModifiers(); }
                                }
                            }
                        }

                        Label {
                            visible: page.shortcutConflict !== ""
                            width: parent.width
                            text: page.shortcutConflict
                            color: Theme.colors.warn
                            font.pixelSize: Theme.type.footnote
                            wrapMode: Text.WordWrap
                            leftPadding: 2
                            topPadding: 0
                        }
                    }
                }

                Item {
                    id: shortcutFooter
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 58

                    Rectangle {
                        width: parent.width
                        height: 1
                        color: Theme.colors.sep
                    }
                    Button {
                        visible: page.selectedCategory !== "App Shortcuts"
                        x: 18
                        anchors.verticalCenter: parent.verticalCenter
                        text: I18n.tr("Restore Defaults")
                        onClicked: {
                            if (page.selectedCategory === "Modifier Keys" || page.selectedCategory === "Input Sources") {
                                page.editCapsIdx = 0;
                                page.editComposeIdx = 0;
                                page.editGrpIdx = 0;
                                page.applyModifiers();
                            } else {
                                page.restoreDefaultShortcuts();
                            }
                        }
                    }
                    Button {
                        anchors.right: parent.right
                        anchors.rightMargin: 18
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(implicitWidth, 64)
                        variant: "primary"
                        text: I18n.tr("Done")
                        onClicked: shortcutsSheet.accept()
                    }
                }
            }
        }
    }

    Sheet {
        id: inputSourcesSheet
        title: I18n.tr("Input Sources")
        primaryText: I18n.tr("Done")
        secondaryText: I18n.tr("Cancel")
        sheetWidth: 500
        onAccepted: page.applyInputSources()

        Section {
            title: I18n.tr("Active Input Sources")
            Repeater {
                model: page.editLayouts
                delegate: Field {
                    required property string modelData
                    title: page.friendlyLayout(modelData)
                    subtitle: modelData
                    Button {
                        text: I18n.tr("Remove")
                        enabled: page.editLayouts.length > 1
                        onClicked: page.removeEditLayout(modelData)
                    }
                }
            }
        }

        Section {
            title: I18n.tr("Add Input Source")
            footer: I18n.tr("Changes apply live to Hyprland. Edit ~/.config/hypr/conf.d/99-local.lua to persist layouts across sessions.")
            Field {
                title: I18n.tr("Keyboard layout")
                Row {
                    spacing: 8
                    SPopUp {
                        model: page.availableLayoutLabels
                        current: page.addLayoutIdx
                        onActivated: i => page.addLayoutIdx = i
                    }
                    Button {
                        text: I18n.tr("Add")
                        onClicked: page.addSelectedLayout()
                    }
                }
            }
        }
    }

    Sheet {
        id: modifiersSheet
        title: I18n.tr("Modifier Keys")
        primaryText: I18n.tr("Done")
        secondaryText: I18n.tr("Cancel")
        leftText: I18n.tr("Restore Defaults")
        sheetWidth: 480
        onLeftClicked: {
            page.editCapsIdx = 0;
            page.editComposeIdx = 0;
            page.editGrpIdx = 0;
        }
        onAccepted: page.applyModifiers()

        Card {
            Field {
                title: I18n.tr("Caps Lock key")
                SPopUp {
                    model: page.capsLabels
                    current: page.editCapsIdx
                    onActivated: i => page.editCapsIdx = i
                }
            }
            Field {
                title: I18n.tr("Compose key")
                SPopUp {
                    model: page.composeLabels
                    current: page.editComposeIdx
                    onActivated: i => page.editComposeIdx = i
                }
            }
            Field {
                title: I18n.tr("Switch input source")
                SPopUp {
                    model: page.grpLabels
                    current: page.editGrpIdx
                    onActivated: i => page.editGrpIdx = i
                }
            }
        }

        Label {
            text: I18n.tr("Applies XKB options live to Hyprland. Persist custom options in ~/.config/hypr/conf.d/99-local.lua.")
            secondary: true
            wrapMode: Text.WordWrap
        }
    }
}
