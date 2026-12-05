import QtQuick
import QtQuick.Effects
import UI
import Quickshell
import Quickshell.Wayland
import "SpotlightMorph.js" as SpotlightMorph
import LerpCore
import "spotlight"

PanelWindow {
    id: spotWin
    required property var host
    required property var panel
    readonly property var dock: host && host.hub ? host.hub.dock : null
    required property var screenInfo
    required property var barPal

    readonly property string inputText: spInput.text
    function clearInputs() { spInput.text = ""; modeInput.text = ""; spot.resetModeState(); }
    function setText(t) { spInput.text = t; }
    function restartFocus() { spFocusTimer.restart(); }
    function dismissModeOverlay() { return spot.dismissModeOverlay(); }

    screen: screenInfo
    // Mapped only while open on Overlay: Hyprland ignores layer changes on already-mapped surfaces.
    visible: host.spotlightEnabled && openish
    readonly property bool openish: panel.pop === "spot" || spot.vis > 0.001
    property bool ready: false

    // Open-only stagger for initial result rows; calm opens and reduced motion skip it.
    readonly property int spStepMs: 12
    readonly property int spStepCap: 7
    property bool entering: false
    function syncOpenState() {
        // Toggle so reopening within the fade window still restarts the row entrance.
        spotWin.entering = false;
        spotWin.entering = panel.pop === "spot" && !host.reduceMotion && !panel.spCalm;
        if (panel.pop === "spot") {
            if (!host.reduceMotion && !panel.spCalm && !panel.spFull && panel.spQuery === "")
                spot.startSplitMorph(true);
            else
                spot.stopSplitMorph(true);
        } else {
            // Freeze current morph frame while fading out; onVisChanged resets once hidden.
            spot.stopSplitMorph(false);
        }
    }
    Component.onCompleted: {
        ready = true;
        if (panel.pop === "spot") {
            var q = panel.spQueryPending || panel.spQuery || "";
            if (q !== "" && spInput.text !== q) spInput.text = q;
            syncOpenState();
            spFocusTimer.restart();
        }
    }
    Connections {
        target: panel
        function onPopChanged() { spotWin.syncOpenState(); }
        function onSpFullChanged() {
            if (panel.spFull) spot.stopSplitMorph(true);
        }
    }
    Timer { interval: 260; running: spotWin.entering; onTriggered: spotWin.entering = false }

    // Cover both animated and target bounds so compositor input-region damage never clips morphs.
    Item {
        id: spotMask
        readonly property real curH: Math.max(spRow.height,
            fullCard.visible ? fullCard.height : 0,
            resPanel.visible ? resPanel.y + resPanel.height : 0)
        readonly property real sw: Math.max(spot.width, spot.targetW) * spot.uiS
        readonly property real topY: Math.min(spot.y, spot.targetY)
        readonly property real botY: Math.max(spot.y + curH * spot.uiS, spot.targetY + spot.openH * spot.uiS)
        x: Math.round((spotRoot.width - sw) / 2)
        y: Math.floor(topY)
        width: spot.visible ? Math.ceil(sw) : 0
        height: spot.visible ? Math.ceil(Math.max(0, botY - topY)) : 0
    }
    mask: Region {
        Region { item: panel.pop === "spot" ? spotMask : null }
        Region { item: (panel.pop === "spot" && clipGhost.visible) ? clipGhost : null }
        Region { item: (panel.pop === "spot" && appPinGhost.visible) ? appPinGhost : null }
    }

    anchors { left: true; right: true; top: true; bottom: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.namespace: "lerp-spotlight"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: panel.pop === "spot" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Item {
        id: spotRoot
        anchors.fill: parent

        ClipDragGhost {
            id: clipGhost
            darkMode: host.panelDarkMode
            textWhite: host.panelTextWhite
            textFont: host.fontForWeight(Font.Normal, host.fontFamily)
            onLaunched: function (e) {
                panel.pop = "";
                if (e) host.clipOpen(e);
            }
        }

        // Cross-surface drag ghost for pinning apps onto the Dock.
        AppPinGhost {
            id: appPinGhost
            property bool pinActive: false
            textWhite: host.panelTextWhite
            boldFont: host.fontForWeight(Font.Bold, host.fontFamily)
            fallbackIconSrc: host.iconSrc("application-x-executable", 56)
            onDragStarted: {
                pinActive = false;
                if (dock) dock.clearPinDrag();
            }
            onDragMoved: function (x, y) {
                overDock = !!(dock && dock.canPinAt(screenInfo.name, screenInfo.x + x, screenInfo.y + y));
                if (!dock) return;
                if (overDock) {
                    if (!pinActive) dock.beginPinDrag(screenInfo.name, screenInfo.x + x, entry);
                    dock.updatePinDrag(screenInfo.name, screenInfo.x + x);
                    pinActive = true;
                } else if (pinActive) {
                    dock.clearPinDrag();
                    pinActive = false;
                }
            }
            onDragDropped: function (pin, droppedEntry) {
                if (pin && droppedEntry && dock) dock.dropPin(screenInfo.name);
                else if (dock) dock.clearPinDrag();
                pinActive = false;
            }
        }

        GlassCtx {
            id: spg
            dark: host.panelDarkMode
            veil: host.panelDarkMode ? 0.6 : 0
            tint: host.glassOpacity
            whiteEdge: false
            // Keep Spotlight on alpha-mask blur so the split shader and discs match.
            analytical: false
        }

        Item {
            id: spot
            z: 10
            readonly property int homeW: Math.min(640, Math.max(360, Math.floor((spotRoot.width - 48) / Math.max(0.5, spot.uiS))))
            readonly property int appsGridW: Math.min(792, Math.max(homeW, Math.floor((spotRoot.width - 48) / Math.max(0.5, spot.uiS))))
            property bool appsListView: false
            property string appsCat: ""
            property string appsHoverName: ""
            property bool appsMenu: false
            property var appsCtxEntry: null
            property real appsCtxX: 0
            property real appsCtxY: 0
            property string actionsTab: "all"       // all | system
            property string clipFilter: "all"       // all | text | url | image | color

            function resetModeState() {
                appsCat = "";
                appsHoverName = "";
                appsMenu = false;
                appsCtxEntry = null;
                actionsTab = "all";
                clipFilter = "all";
            }
            function dismissModeOverlay() {
                if (appsCtxEntry !== null) { appsCtxEntry = null; return true; }
                if (appsMenu) { appsMenu = false; return true; }
                if (panel.spMode === "apps" && appsCat !== "") { appsCat = ""; appsHoverName = ""; return true; }
                if (panel.spMode === "clip" && clipFilter !== "all") { clipFilter = "all"; panel.spSel = 0; return true; }
                return false;
            }

            readonly property real maxPanelH: Math.max(240, (spotRoot.height - host.barH - 48) / Math.max(0.5, spot.uiS))
            readonly property real targetPanelH: {
                var raw = spRow.height;
                if (panel.spMode === "apps") raw = appsBody.preferredHeight;
                else if (panel.spMode === "actions") raw = actionsBody.preferredHeight;
                else if (panel.spMode === "clip") raw = clipBody.preferredHeight;
                else if (panel.spMode === "emoji") raw = emojiBody.preferredHeight;
                return Math.min(maxPanelH, raw);
            }
            readonly property real targetW: (panel.spMode === "apps" && !appsListView) ? appsGridW : homeW
            width: targetW
            Behavior on width {
                enabled: spot.vis > 0.99
                NumberAnimation { duration: host.reduceMotion ? 0 : Theme.slow; easing.type: Easing.OutCubic }
            }
            height: panel.spFull ? fullCard.height : (resPanel.visible ? resPanel.y + resPanel.height : spRow.height)
            readonly property real openH: panel.spFull ? targetPanelH : (resPanel.visible ? resPanel.y + resPanel.targetH : spRow.height)
            readonly property real targetY: Math.max(host.barH + 16, Math.min(Math.round(spotRoot.height * 0.24), Math.round((spotRoot.height - openH * uiS) / 2)))
            x: Math.round((spotRoot.width - width) / 2)
            y: targetY
            Behavior on y {
                enabled: spot.vis > 0.99
                NumberAnimation { duration: host.reduceMotion ? 0 : Theme.slow; easing.type: Easing.OutCubic }
            }

            readonly property bool spotOpen: spotWin.ready && panel.pop === "spot"
            readonly property int visMs: host.reduceMotion ? 0 : (spotOpen ? Theme.base : 160)
            readonly property int visEase: spotOpen ? Easing.OutCubic : Easing.InCubic
            // Behaviors avoid State/Transition dipping vis to 0 and briefly unmapping the window on close.
            property real vis: spotOpen ? 1 : 0
            Behavior on vis { NumberAnimation { duration: spot.visMs; easing.type: spot.visEase } }
            onVisChanged: if (vis <= 0.001 && panel.pop !== "spot") { stopSplitMorph(true); panel.spResetClosed(); }
            opacity: vis
            visible: vis > 0.001
            readonly property real uiS: host.barPopupScale
            scale: spotOpen ? uiS : uiS * (panel.spCalm ? 0.98 : 0.97)
            Behavior on scale { NumberAnimation { duration: spot.visMs; easing.type: spot.visEase } }
            transformOrigin: Item.Top

            readonly property bool joined: !panel.spFull && resPanel.items.length > 0
            onJoinedChanged: {
                if (joined) stopSplitMorph(true);
                else if (panel.pop === "spot" && !panel.spFull && !host.reduceMotion && vis > 0.5) startSplitMorph(false);
            }

            readonly property int navGap: 10
            readonly property int navPitch: 48 + navGap
            readonly property real restPillW: spot.homeW - 4 * navPitch
            property bool splitMorphActive: false
            property real splitT: 1
            property int splitHoldMs: 0
            readonly property var metaState: SpotlightMorph.evaluate(spot.splitT, spot.homeW, 48, spot.navGap, 4)
            readonly property bool showMetaGlass: spot.splitMorphActive && !spot.joined && !panel.spFull

            function startSplitMorph(withHold) {
                splitAnim.stop();
                if (host.reduceMotion || panel.spCalm || panel.spFull) {
                    splitMorphActive = false;
                    splitT = 1;
                    return;
                }
                splitHoldMs = withHold ? 210 : 0;
                splitT = 0;
                splitMorphActive = true;
                splitAnim.restart();
            }
            function stopSplitMorph(reset) {
                splitAnim.stop();
                if (reset) {
                    splitMorphActive = false;
                    splitT = 1;
                }
            }

            SequentialAnimation {
                id: splitAnim
                PauseAnimation { duration: spot.splitHoldMs }
                NumberAnimation { target: spot; property: "splitT"; from: 0; to: 1; duration: 460; easing.type: Easing.Linear }
                ScriptAction { script: { spot.splitT = 1; spot.splitMorphActive = false; } }
            }

            Connections {
                target: panel
                function onSpFullChanged() {
                    if (!panel.spFull && panel.pop === "spot" && !host.reduceMotion && spot.vis > 0.5 && !spot.joined)
                        spot.startSplitMorph(false);
                }
            }

            Timer { id: spHoverClear; interval: 350; onTriggered: panel.spHoverLabel = "" }
            Timer {
                id: spFocusTimer
                interval: 60
                running: spotWin.openish
                onTriggered: (panel.spFull ? modeInput : spInput).forceActiveFocus()
            }

            Item {
                id: spRow
                z: 2
                x: Math.round((spot.width - spot.homeW) / 2)
                width: spot.homeW
                height: 48
                opacity: !panel.spFull ? 1 : 0
                visible: opacity > 0.001
                Behavior on opacity { NumberAnimation { duration: host.reduceMotion ? 0 : Theme.fast; easing.type: Easing.OutCubic } }

                Item {
                    id: spMetaLayer
                    z: 0
                    anchors.fill: parent
                    visible: spot.showMetaGlass
                    opacity: Math.max(0, 1 - resPanel.opacity)
                    readonly property color fillCol: spg.solid
                        ? (spg.dark ? "#1b1b1d" : "#f3f3f5")
                        : GlassPolicy.paneColor(spg.dark, spg.tint)
                    readonly property color borderCol: (spg.solid || GlassPolicy.nativeLiquid)
                        ? "transparent"
                        : (spg.dark ? Qt.rgba(0, 0, 0, 0.45) : Qt.rgba(0, 0, 0, 0.12))
                    readonly property vector2d btn0: Qt.vector2d(spot.metaState.cx[0], spot.metaState.rad[0])
                    readonly property vector2d btn1: Qt.vector2d(spot.metaState.cx[1], spot.metaState.rad[1])
                    readonly property vector2d btn2: Qt.vector2d(spot.metaState.cx[2], spot.metaState.rad[2])
                    readonly property vector2d btn3: Qt.vector2d(spot.metaState.cx[3], spot.metaState.rad[3])

                    ShaderEffect {
                        visible: spMetaLayer.visible
                        x: -4; y: -4
                        width: spRow.width + 8
                        height: spRow.height + 8
                        fragmentShader: Qt.resolvedUrl("../spotlightmeta.frag.qsb")
                        property vector2d itemSize: Qt.vector2d(width, height)
                        property vector2d rowSize: Qt.vector2d(spRow.width, spRow.height)
                        property real pad: 4
                        property real pillW: spot.metaState.pillW
                        property real cornerR: 24
                        property real kPill: spot.metaState.kPill
                        property real kBtn: spot.metaState.kBtn
                        property vector2d btn0: spMetaLayer.btn0
                        property vector2d btn1: spMetaLayer.btn1
                        property vector2d btn2: spMetaLayer.btn2
                        property vector2d btn3: spMetaLayer.btn3
                        property vector4d fillRgba: Qt.vector4d(spMetaLayer.fillCol.r, spMetaLayer.fillCol.g, spMetaLayer.fillCol.b, spMetaLayer.fillCol.a)
                        property vector4d borderRgba: Qt.vector4d(spMetaLayer.borderCol.r, spMetaLayer.borderCol.g, spMetaLayer.borderCol.b, spMetaLayer.borderCol.a)
                    }
                }

                Item {
                    id: spPill
                    z: 1
                    x: 0
                    width: spot.joined ? spot.homeW : (spot.splitMorphActive ? spot.metaState.pillW : spot.restPillW)
                    Behavior on width { enabled: !spot.splitMorphActive; NumberAnimation { duration: host.reduceMotion ? 0 : 200; easing.type: Easing.OutCubic } }
                    height: 48
                    GGlass {
                        visible: !spot.showMetaGlass; anchors.fill: parent; gx: spg; cornerR: 24; analytical: false
                        opacity: spot.joined ? 0 : 1
                        Behavior on opacity { NumberAnimation { duration: host.reduceMotion ? 0 : 160; easing.type: Easing.OutCubic } }
                    }
                    MenuBorder {
                        visible: !spot.showMetaGlass && !Theme.glassCompositorRim; amount: 0.3; anchors.fill: parent; cornerR: 24; dark: host.panelDarkMode; tint: host.menuBorderColor
                        opacity: spot.joined ? 0 : 1
                        Behavior on opacity { NumberAnimation { duration: host.reduceMotion ? 0 : 160; easing.type: Easing.OutCubic } }
                    }
                    BarGlyph {
                        x: 18; anchors.verticalCenter: parent.verticalCenter
                        width: 18; height: 18
                        kind: "search"; color: barPal.fg2
                    }
                    MorphText {
                        x: spInput.x + 3
                        width: spInput.width
                        anchors.verticalCenter: parent.verticalCenter
                        visible: spInput.text === ""
                        animateWidth: false
                        duration: 460
                        blurMax: 48
                        text: panel.spHoverLabel !== "" ? panel.spHoverLabel : I18n.tr("Spotlight Search")
                        color: barPal.fg2
                        font.family: host.fontForWeight(Font.Normal, barPal.fam); font.pixelSize: 17
                        elide: Text.ElideRight
                    }
                    TextInput {
                        id: spInput
                        x: 46
                        width: Math.max(40, parent.width - 46 - 44)
                        anchors.verticalCenter: parent.verticalCenter
                        clip: true
                        color: barPal.fg
                        selectionColor: host.accent
                        selectedTextColor: "white"
                        font.family: host.fontForWeight(Font.Normal, barPal.fam); font.pixelSize: 17
                        horizontalAlignment: /[\u0590-\u08ff]/.test(text) ? Text.AlignRight : Text.AlignLeft
                        onTextChanged: {
                            if (panel.spFull) return;
                            panel.spSetQuery(text);
                            if (/^(file|find)\s+/i.test(text) && text.replace(/^(file|find)\s+/i, "").trim() === "")
                                host.loadRecents();
                        }
                        Keys.onPressed: event => panel.spKey(event)
                    }
                    ClearButton {
                        id: spClear
                        anchors.right: parent.right; anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        shown: spInput.text !== "" && !panel.spFull
                        popScale: true
                        darkMode: host.panelDarkMode
                        reduceMotion: host.reduceMotion
                        fgColor: barPal.fg2
                        onTriggered: { spInput.text = ""; spInput.forceActiveFocus(); }
                    }
                }
                Repeater {
                    model: [
                        { k: "appstore", id: "apps", label: I18n.tr("Apps") },
                        { k: "folder", id: "files", label: I18n.tr("Files") },
                        { k: "layers", id: "actions", label: I18n.tr("Actions") },
                        { k: "clipboard", id: "clip", label: I18n.tr("Clipboard") }
                    ]
                    delegate: CCBtn {
                        id: navBtn
                        required property var modelData
                        required property int index
                        z: 1
                        t: barPal; gx: spg
                        d: 48
                        x: spot.splitMorphActive ? (spot.metaState.cx[index] - width / 2) : (spot.restPillW + spot.navGap + index * spot.navPitch)
                        y: 0
                        hideGlass: spot.showMetaGlass
                        iconOpacity: spot.splitMorphActive ? spot.metaState.iconA[index] : 1
                        iconBlur: spot.splitMorphActive ? spot.metaState.iconBlur[index] : 0
                        iconScale: spot.splitMorphActive ? spot.metaState.iconScale[index] : 1
                        matchMenuBorder: true
                        opacity: spot.joined ? 0 : 1
                        enabled: !spot.joined && (!spot.splitMorphActive || spot.splitT > 0.35)
                        Behavior on opacity {
                            enabled: !spot.splitMorphActive
                            NumberAnimation { duration: host.reduceMotion ? 0 : Theme.fast; easing.type: Easing.OutCubic }
                        }
                        bounce: true
                        kind: modelData.k
                        on: modelData.id === "files" ? (panel.spMode === "home" && /^(file|find)\s/i.test(panel.spQuery)) : panel.spMode === modelData.id
                        HoverHandler {
                            onHoveredChanged: {
                                if (hovered) {
                                    if (!spot.splitMorphActive || spot.splitT > 0.45) {
                                        spHoverClear.stop();
                                        panel.spHoverLabel = modelData.label;
                                    }
                                } else if (panel.spHoverLabel === modelData.label) {
                                    spHoverClear.restart();
                                }
                            }
                        }
                        onClicked: {
                            if (modelData.id === "files") {
                                if (panel.spMode !== "home") panel.spSetMode("home");
                                spInput.text = /^(file|find)\s/i.test(spInput.text) ? "" : "file ";
                                spInput.cursorPosition = spInput.text.length;
                                spInput.forceActiveFocus();
                            } else {
                                panel.spSetMode(panel.spMode === modelData.id ? "home" : modelData.id);
                            }
                        }
                    }
                }
            }

            Item {
                id: resPanel
                readonly property int pad: 8
                readonly property int listTop: pad + spRow.height + 4
                x: Math.round((spot.width - spot.homeW) / 2) - pad
                y: -pad
                width: spot.homeW + 2 * pad
                readonly property var items: panel.spFull ? [] : panel.spResults
                readonly property int liveRows: items.length > 0
                    ? Math.min(items.length, /^(file|find)\s+/i.test(panel.spQuery) ? 5 : 99)
                    : 0
                property int keepRows: 1
                onLiveRowsChanged: if (liveRows > 0) keepRows = liveRows
                onSelIdxChanged: {
                    if (panel.spHover) { panel.spHover = false; return; }
                    var top = selIdx * 46, vh = resFlick.height;
                    if (top < resFlick.contentY) resFlick.contentY = top;
                    else if (top + 46 > resFlick.contentY + vh) resFlick.contentY = top + 46 - vh;
                }
                readonly property int selIdx: Math.max(0, Math.min(panel.spSel, items.length - 1))
                opacity: (!panel.spFull && items.length > 0) ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: host.reduceMotion ? 0 : 160; easing.type: Easing.OutCubic } }
                readonly property real targetH: Math.min(spot.maxPanelH, listTop + (liveRows > 0 ? liveRows : keepRows) * 46 + pad)
                height: targetH
                Behavior on height { enabled: resPanel.visible; NumberAnimation { duration: host.reduceMotion ? 0 : Theme.base; easing.type: Easing.OutCubic } }
                GGlass { anchors.fill: parent; gx: spg; cornerR: 28; analytical: false }
                MenuBorder { visible: !Theme.glassCompositorRim; amount: 0.3; anchors.fill: parent; cornerR: 28; dark: host.panelDarkMode; tint: host.menuBorderColor }
                Item {
                    x: 8; y: resPanel.listTop
                    width: parent.width - 16
                    height: parent.height - resPanel.listTop - resPanel.pad
                    clip: true
                    Flickable {
                        id: resFlick
                        anchors.fill: parent
                        contentWidth: width
                        contentHeight: resPanel.items.length * 46
                        boundsBehavior: Flickable.StopAtBounds
                        interactive: contentHeight > height
                        flickableDirection: Flickable.VerticalFlick
                        Behavior on contentY { enabled: !resFlick.moving && !resFlick.dragging; NumberAnimation { duration: host.reduceMotion ? 0 : Theme.fast; easing.type: Easing.OutCubic } }
                        Rectangle {
                            y: resPanel.selIdx * 46
                            width: parent.width; height: 46; radius: 14
                            color: (resPanel.items[resPanel.selIdx] && resPanel.items[resPanel.selIdx].confirm === true
                                    && panel.armed === resPanel.items[resPanel.selIdx].title) ? "#FF453A" : host.accent
                            Behavior on y { NumberAnimation { duration: host.reduceMotion ? 0 : Theme.fast; easing.type: Easing.OutCubic } }
                            Behavior on color { ColorAnimation { duration: host.reduceMotion ? 0 : Theme.fast } }
                        }
                        Column {
                            width: parent.width
                            Repeater {
                                model: resPanel.items
                                delegate: Item {
                                    id: rr
                                    required property var modelData
                                    required property int index
                                    readonly property string ico: (modelData && modelData.icon) ? String(modelData.icon) : ""
                                    readonly property bool twoLine: !!(modelData && modelData.path)
                                    readonly property bool sel: index === Math.min(panel.spSel, resPanel.items.length - 1)
                                    readonly property bool armedNow: modelData.confirm === true && panel.armed === modelData.title
                                    width: parent.width
                                    height: 46
                                    property real enterY: 0
                                    transform: Translate { y: rr.enterY }
                                    Component.onCompleted: {
                                        if (spotWin.entering) { rr.opacity = 0; rr.enterY = 4; rowEnter.start(); }
                                    }
                                    SequentialAnimation {
                                        id: rowEnter
                                        PauseAnimation { duration: Math.min(rr.index, spotWin.spStepCap) * spotWin.spStepMs }
                                        ParallelAnimation {
                                            NumberAnimation { target: rr; property: "opacity"; to: 1; duration: host.reduceMotion ? 0 : Theme.fast; easing.type: Easing.OutCubic }
                                            NumberAnimation { target: rr; property: "enterY"; to: 0; duration: host.reduceMotion ? 0 : Theme.fast; easing.type: Easing.OutCubic }
                                        }
                                    }
                                    Item {
                                        x: 12
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 30; height: 30
                                        Image {
                                            visible: rr.ico !== ""
                                            anchors.fill: parent
                                            source: host.iconSrc(rr.ico, 30)
                                            sourceSize: Qt.size(64, 64)
                                            fillMode: Image.PreserveAspectFit
                                            asynchronous: true
                                            smooth: true
                                            layer.enabled: !rr.twoLine && Theme.iconStyle === "tinted" && String(Theme.iconTintShaderUrl) !== ""
                                            layer.smooth: true
                                            layer.effect: ShaderEffect {
                                                property color tintColor: Theme.accent
                                                property real darkTheme: Theme.dark ? 1.0 : 0.0
                                                property real pressed: 0.0
                                                fragmentShader: Theme.iconTintShaderUrl
                                            }
                                        }
                                        BarGlyph {
                                            visible: rr.ico === ""
                                            anchors.centerIn: parent
                                            width: 20; height: 20
                                            kind: (rr.modelData && rr.modelData.glyph) ? rr.modelData.glyph : ""
                                            color: rr.sel ? "white" : barPal.fg
                                        }
                                    }
                                    Text {
                                        x: 54
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.verticalCenterOffset: rr.twoLine ? -8 : 0
                                        width: rr.twoLine ? parent.width - 54 - 16
                                               : parent.width - 54 - 16 - Math.min(rowSub.implicitWidth, parent.width * 0.4) - 12
                                        elide: Text.ElideRight
                                        text: rr.armedNow ? I18n.tr("Press Return again to confirm") : (rr.modelData ? rr.modelData.title : "")
                                        color: rr.sel ? "white" : barPal.fg
                                        font.family: host.fontForWeight(Font.Normal, barPal.fam); font.pixelSize: 14
                                    }
                                    Text {
                                        id: rowSub
                                        x: rr.twoLine ? 54 : parent.width - 16 - width
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.verticalCenterOffset: rr.twoLine ? 9 : 0
                                        width: rr.twoLine ? parent.width - 54 - 16 : Math.min(implicitWidth, parent.width * 0.4)
                                        elide: rr.twoLine ? Text.ElideMiddle : Text.ElideRight
                                        text: rr.modelData ? rr.modelData.sub : ""
                                        color: rr.sel ? Qt.rgba(1, 1, 1, 0.8) : barPal.fg2
                                        font.family: host.fontForWeight(Font.Normal, barPal.fam); font.pixelSize: rr.twoLine ? 11 : 12
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onEntered: { if (panel.spSel !== rr.index) { panel.spHover = true; panel.spSel = rr.index; } }
                                        onClicked: panel.spActivate(rr.index)
                                    }
                                }
                            }
                        }
                    }
                    LiquidScrollBar { flick: resFlick; compact: true; alwaysVisible: true; anchors.right: parent.right; anchors.rightMargin: 2; anchors.top: parent.top; anchors.topMargin: resPanel.listTop + 4; anchors.bottom: parent.bottom; anchors.bottomMargin: 6; dark: host.panelDarkMode }
                }
            }

            Item {
                id: fullCard
                z: 3
                x: 0; y: 0
                width: spot.width
                height: panel.spFull ? spot.targetPanelH : 48
                Behavior on height {
                    enabled: spot.vis > 0.99
                    NumberAnimation { duration: host.reduceMotion ? 0 : Theme.slow; easing.type: Easing.OutCubic }
                }
                property real cornerR: panel.spFull ? 28 : 24
                Behavior on cornerR {
                    enabled: spot.vis > 0.99
                    NumberAnimation { duration: host.reduceMotion ? 0 : Theme.base; easing.type: Easing.OutCubic }
                }
                opacity: panel.spFull ? 1 : 0
                visible: opacity > 0.001
                Behavior on opacity { NumberAnimation { duration: host.reduceMotion ? 0 : Theme.fast; easing.type: Easing.OutCubic } }

                GGlass { anchors.fill: parent; gx: spg; cornerR: fullCard.cornerR; analytical: false }
                MenuBorder { visible: !Theme.glassCompositorRim; amount: 0.3; anchors.fill: parent; cornerR: fullCard.cornerR; dark: host.panelDarkMode; tint: host.menuBorderColor }

                Item {
                    id: modeHeader
                    x: 0; y: 0
                    width: parent.width
                    height: 54

                    readonly property string modeGlyph: ({ apps: "appstore", actions: "layers", clip: "clipboard", emoji: "smile" })[panel.spMode] || "search"
                    readonly property string modePlaceholder: ({
                        apps: I18n.tr("Applications"), actions: I18n.tr("Actions"), clip: I18n.tr("Clipboard"), emoji: I18n.tr("Emoji")
                    })[panel.spMode] || I18n.tr("Spotlight Search")
                    readonly property string activeChipLabel: panel.spMode === "apps" ? spot.appsCat
                        : (panel.spMode === "clip" && spot.clipFilter !== "all" ? clipBody.filterLabel(spot.clipFilter) : "")
                    readonly property bool hasMenuBtn: panel.spMode === "apps" || panel.spMode === "clip"

                    BarGlyph {
                        x: 20
                        anchors.verticalCenter: parent.verticalCenter
                        width: 20; height: 20
                        kind: modeHeader.modeGlyph
                        color: barPal.fg2
                    }

                    Rectangle {
                        id: modeChip
                        visible: modeHeader.activeChipLabel !== ""
                        x: 50
                        anchors.verticalCenter: parent.verticalCenter
                        width: visible ? (modeChipText.implicitWidth + 20) : 0
                        height: 28
                        radius: 8
                        color: host.panelDarkMode ? Qt.rgba(1, 1, 1, chipMa.containsMouse ? 0.22 : 0.14) : Qt.rgba(0, 0, 0, chipMa.containsMouse ? 0.14 : 0.08)
                        Behavior on color { ColorAnimation { duration: host.reduceMotion ? 0 : Theme.fast } }
                        Text {
                            id: modeChipText
                            anchors.centerIn: parent
                            text: modeHeader.activeChipLabel
                            color: barPal.fg
                            font.family: host.fontForWeight(Font.Medium, barPal.fam); font.pixelSize: 15; font.weight: Font.Medium
                        }
                        MouseArea {
                            id: chipMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (panel.spMode === "apps") { spot.appsCat = ""; spot.appsHoverName = ""; }
                                else if (panel.spMode === "clip") { spot.clipFilter = "all"; panel.spSel = 0; }
                                modeInput.forceActiveFocus();
                            }
                        }
                    }

                    Rectangle {
                        visible: panel.spMode === "apps" && spot.appsCat !== "" && modeInput.text === "" && spot.appsHoverName !== ""
                        x: modeChip.x + modeChip.width + 8
                        anchors.verticalCenter: parent.verticalCenter
                        width: visible ? Math.min(modeGhostText.implicitWidth + 18, 220) : 0
                        height: 28
                        radius: 8
                        color: host.panelDarkMode ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.06)
                        Text {
                            id: modeGhostText
                            anchors.centerIn: parent
                            width: parent.width - 16
                            elide: Text.ElideRight
                            text: "\u2014 " + spot.appsHoverName
                            color: barPal.fg2
                            font.family: host.fontForWeight(Font.Normal, barPal.fam); font.pixelSize: 15
                        }
                    }

                    Text {
                        x: modeInput.x + 2
                        anchors.verticalCenter: parent.verticalCenter
                        visible: modeInput.text === "" && modeHeader.activeChipLabel === ""
                        text: modeHeader.modePlaceholder
                        color: barPal.fg3
                        font.family: host.fontForWeight(Font.Normal, barPal.fam); font.pixelSize: 21
                    }

                    TextInput {
                        id: modeInput
                        x: modeChip.visible ? (modeChip.x + modeChip.width + 10) : 50
                        width: Math.max(40, parent.width - x - (modeHeader.hasMenuBtn ? 54 : 24) - (modeClear.visible ? 28 : 0))
                        anchors.verticalCenter: parent.verticalCenter
                        clip: true
                        color: barPal.fg
                        selectionColor: host.accent
                        selectedTextColor: "white"
                        font.family: host.fontForWeight(Font.Normal, barPal.fam); font.pixelSize: 21
                        onTextChanged: if (panel.spFull) panel.spSetQuery(text)
                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Backspace && text === "" && modeHeader.activeChipLabel !== "") {
                                if (panel.spMode === "apps") { spot.appsCat = ""; spot.appsHoverName = ""; }
                                else if (panel.spMode === "clip") { spot.clipFilter = "all"; panel.spSel = 0; }
                                event.accepted = true;
                                return;
                            }
                            if (panel.spMode === "clip" && spot.clipFilter !== "all" && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
                                const list = clipBody.filteredItems;
                                if (list.length > 0) {
                                    const it = list[Math.max(0, Math.min(panel.spSel, list.length - 1))];
                                    panel.pop = "";
                                    if (event.modifiers & Qt.ShiftModifier) host.clipPick(it, false);
                                    else if (it && it.run) it.run();
                                }
                                event.accepted = true;
                                return;
                            }
                            if (panel.spMode === "actions" && spot.actionsTab !== "all" && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
                                const alist = actionsBody.filteredItems;
                                if (alist.length > 0) {
                                    const ai = alist[Math.max(0, Math.min(panel.spSel, alist.length - 1))];
                                    if (ai) {
                                        if (ai.confirm === true && panel.armed !== ai.title) panel.armed = ai.title;
                                        else { panel.pop = ""; if (ai.run) ai.run(); }
                                    }
                                }
                                event.accepted = true;
                                return;
                            }
                            panel.spKey(event);
                        }
                    }

                    ClearButton {
                        id: modeClear
                        anchors.right: parent.right
                        anchors.rightMargin: modeHeader.hasMenuBtn ? 50 : 18
                        anchors.verticalCenter: parent.verticalCenter
                        shown: modeInput.text !== ""
                        darkMode: host.panelDarkMode
                        reduceMotion: host.reduceMotion
                        fgColor: barPal.fg2
                        onTriggered: { modeInput.text = ""; modeInput.forceActiveFocus(); }
                    }

                    Item {
                        visible: modeHeader.hasMenuBtn
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        width: 28; height: 28
                        Rectangle {
                            anchors.fill: parent; radius: 14
                            readonly property bool menuOpen: (panel.spMode === "apps" && spot.appsMenu) || (panel.spMode === "clip" && panel.clipMenu)
                            color: host.panelDarkMode
                                ? Qt.rgba(1, 1, 1, menuOpen ? 0.18 : (dotsMa.containsMouse ? 0.12 : 0))
                                : Qt.rgba(0, 0, 0, menuOpen ? 0.12 : (dotsMa.containsMouse ? 0.08 : 0))
                            Behavior on color { ColorAnimation { duration: host.reduceMotion ? 0 : Theme.fast } }
                        }
                        BarGlyph { anchors.centerIn: parent; width: 18; height: 18; kind: "dots"; color: barPal.fg2 }
                        MouseArea {
                            id: dotsMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (panel.spMode === "apps") { spot.appsCtxEntry = null; spot.appsMenu = !spot.appsMenu; }
                                else if (panel.spMode === "clip") panel.clipMenu = !panel.clipMenu;
                            }
                        }
                    }

                    Rectangle {
                        x: 0; y: parent.height - 1
                        width: parent.width; height: 1
                        color: barPal.sep
                    }
                }

                Item {
                    id: modeContentHost
                    x: 0; y: 54
                    width: parent.width
                    height: Math.max(0, parent.height - 54)
                    clip: true

                    Connections {
                        target: panel
                        function onSpSelChanged() {
                            if (!panel.spFull) return;
                            if (panel.spHover) { panel.spHover = false; return; }
                            if (panel.spMode === "actions" && actionsBody.filteredItems.length > 0)
                                actionsListView.positionViewAtIndex(Math.min(panel.spSel, actionsBody.filteredItems.length - 1), ListView.Contain);
                            else if (panel.spMode === "clip" && clipBody.filteredItems.length > 0)
                                clipListView.positionViewAtIndex(Math.min(panel.spSel, clipBody.filteredItems.length - 1), ListView.Contain);
                            else if (panel.spMode === "emoji")
                                emojiBody.scrollToSelected();
                        }
                    }

                    ModeBody {
                        id: appsBody
                        modeId: "apps"
                        currentMode: panel.spMode
                        reduceMotion: host.reduceMotion

                        function sortByName(arr) {
                            arr.sort((a, b) => String(a.entry.name || "").toLowerCase().localeCompare(String(b.entry.name || "").toLowerCase()));
                            return arr;
                        }

                        readonly property bool appsActive: spotWin.openish && panel.spMode === "apps"
                        readonly property bool searching: panel.spQuery.trim() !== ""
                        readonly property bool showHomeLayout: !spot.appsListView && spot.appsCat === "" && !searching
                        readonly property var suggestions: (host.appSections && host.appSections.length > 0 && host.appSections[0].apps)
                            ? host.appSections[0].apps.slice(0, 7) : []
                        readonly property var categoryNames: {
                            const out = [];
                            const secs = host.appSections || [];
                            for (let i = 1; i < secs.length; i++) {
                                if (secs[i].apps && secs[i].apps.length > 0) out.push(secs[i].name);
                            }
                            return out;
                        }
                        readonly property var allAppsAlpha: {
                            const seen = {};
                            const out = [];
                            const secs = host.appSections || [];
                            const start = secs.length > 1 ? 1 : 0;
                            for (let i = start; i < secs.length; i++) {
                                const list = secs[i].apps || [];
                                for (let j = 0; j < list.length; j++) {
                                    const e = list[j];
                                    if (!e || seen[e.id]) continue;
                                    seen[e.id] = true;
                                    out.push({ entry: e, cat: secs[i].name });
                                }
                            }
                            return sortByName(out);
                        }
                        readonly property var filteredApps: {
                            if (searching) {
                                const secs = host.appSearchSection(panel.spQuery) || [];
                                const hits = (secs.length > 0 && secs[0].apps) ? secs[0].apps : [];
                                const out = [];
                                const catMap = {};
                                const all = allAppsAlpha;
                                for (let a = 0; a < all.length; a++) catMap[all[a].entry.id] = all[a].cat;
                                for (let i = 0; i < hits.length; i++) {
                                    const h = hits[i];
                                    const c = catMap[h.id] || "";
                                    if (spot.appsCat !== "" && c !== spot.appsCat) continue;
                                    out.push({ entry: h, cat: c });
                                }
                                return out;
                            }
                            if (spot.appsCat !== "") {
                                const secs = host.appSections || [];
                                for (let k = 1; k < secs.length; k++) {
                                    if (secs[k].name === spot.appsCat)
                                        return sortByName((secs[k].apps || []).map(e => ({ entry: e, cat: secs[k].name })));
                                }
                                return [];
                            }
                            return allAppsAlpha;
                        }
                        readonly property real preferredHeight: spot.appsListView
                            ? Math.max(320, Math.min(520, 54 + (showHomeLayout ? 44 : 0) + filteredApps.length * 44 + 20))
                            : 548
                        readonly property int cellW: Math.floor((width - 32) / 7)
                        readonly property int cellH: 98

                        Flickable {
                            id: appsCatStrip
                            visible: spot.appsCat === "" && !appsBody.searching && appsBody.categoryNames.length > 0
                            x: 18; y: 0
                            width: parent.width - 36
                            height: visible ? 44 : 0
                            contentWidth: appsCatRow.implicitWidth
                            contentHeight: height
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            flickableDirection: Flickable.HorizontalFlick

                            Row {
                                id: appsCatRow
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 8
                                Repeater {
                                    model: appsBody.categoryNames
                                    delegate: FilterPill {
                                        required property string modelData
                                        label: modelData
                                        toggleable: false
                                        darkMode: host.panelDarkMode
                                        reduceMotion: host.reduceMotion
                                        fgColor: barPal.fg
                                        fontFamily: host.fontForWeight(Font.Normal, barPal.fam)
                                        onTriggered: {
                                            spot.appsCat = modelData;
                                            spot.appsHoverName = "";
                                            appsFlick.contentY = 0;
                                            modeInput.forceActiveFocus();
                                        }
                                    }
                                }
                            }
                        }

                        component SpotAppCell: AppGridCell {
                            id: cell
                            property bool trackHover: false
                            width: appsBody.cellW; height: appsBody.cellH
                            darkMode: host.panelDarkMode; reduceMotion: host.reduceMotion; fgColor: barPal.fg
                            normalFont: host.fontForWeight(Font.Normal, barPal.fam)
                            boldFont: host.fontForWeight(Font.Bold, barPal.fam)
                            iconSource: host.iconSrc(e.icon, 56)
                            dragRoot: spotRoot; cardRoot: fullCard
                            onHoverChanged: function (h) {
                                if (!trackHover) return;
                                if (h) spot.appsHoverName = cell.e.name;
                                else if (spot.appsHoverName === cell.e.name) spot.appsHoverName = "";
                            }
                            onContextRequested: function (cx, cy) {
                                spot.appsMenu = false; spot.appsCtxEntry = cell.e;
                                spot.appsCtxX = Math.min(fullCard.width - 172, Math.max(12, cx));
                                spot.appsCtxY = Math.min(fullCard.height - 96, Math.max(58, cy));
                            }
                            onPinDragStarted: function (x, y, src) { appPinGhost.start(cell.e, x, y, src); }
                            onPinDragMoved: function (x, y) { appPinGhost.move(x, y); }
                            onPinDragEnded: function (commit) { appPinGhost.drop(commit && appPinGhost.overDock); }
                            onActivated: { panel.pop = ""; host.launchApp(cell.e); }
                        }

                        GridView {
                            id: appsFlick
                            visible: !spot.appsListView
                            x: 16
                            y: appsCatStrip.visible ? 44 : 10
                            width: Math.max(0, parent.width - 32)
                            height: Math.max(0, parent.height - y - 6)
                            cellWidth: Math.max(1, appsBody.cellW)
                            cellHeight: appsBody.cellH
                            cacheBuffer: appsBody.cellH * 2
                            bottomMargin: 16
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            model: appsBody.appsActive && !spot.appsListView ? appsBody.filteredApps : []

                            header: Column {
                                id: appsHeader
                                width: appsFlick.width
                                readonly property bool showSuggestions: appsBody.showHomeLayout && appsBody.suggestions.length > 0
                                height: showSuggestions ? implicitHeight : 0
                                spacing: 0

                                Grid {
                                    visible: appsHeader.showSuggestions
                                    width: parent.width
                                    columns: 7
                                    Repeater {
                                        model: appsBody.appsActive && !spot.appsListView && appsHeader.showSuggestions ? appsBody.suggestions : []
                                        delegate: SpotAppCell {
                                            required property var modelData
                                            e: modelData
                                        }
                                    }
                                }

                                Item {
                                    visible: appsHeader.showSuggestions
                                    width: parent.width
                                    height: appsHeader.showSuggestions ? 14 : 0
                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: parent.width; height: 1
                                        color: barPal.sep
                                    }
                                }
                            }

                            delegate: SpotAppCell {
                                required property var modelData
                                e: modelData.entry
                                trackHover: true
                            }
                        }
                        Text {
                            visible: !spot.appsListView && appsBody.filteredApps.length === 0
                            x: appsFlick.x; y: appsFlick.y
                            width: appsFlick.width
                            height: 120
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: I18n.tr("No Results")
                            color: barPal.fg2
                            font.family: host.fontForWeight(Font.Normal, barPal.fam); font.pixelSize: 14
                        }
                        LiquidScrollBar {
                            visible: !spot.appsListView
                            flick: appsFlick; compact: true; alwaysVisible: true
                            anchors.right: parent.right; anchors.rightMargin: 4
                            anchors.top: appsFlick.top; anchors.topMargin: 4
                            anchors.bottom: appsFlick.bottom; anchors.bottomMargin: 4
                            dark: host.panelDarkMode
                        }

                        ListView {
                            id: appsList
                            visible: spot.appsListView
                            x: 10
                            y: appsCatStrip.visible ? 44 : 8
                            width: parent.width - 20
                            height: Math.max(0, parent.height - y - 8)
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            model: appsBody.appsActive && spot.appsListView ? appsBody.filteredApps : []
                            delegate: Item {
                                id: alr
                                required property var modelData
                                required property int index
                                readonly property var e: modelData.entry
                                readonly property bool sel: alMa.containsMouse
                                width: ListView.view.width
                                height: 44
                                Rectangle {
                                    anchors.fill: parent
                                    anchors.topMargin: 2; anchors.bottomMargin: 2
                                    radius: 11
                                    color: host.accent
                                    opacity: alr.sel ? 1 : 0
                                    Behavior on opacity { NumberAnimation { duration: host.reduceMotion ? 0 : Theme.fast } }
                                }
                                Image {
                                    x: 12; anchors.verticalCenter: parent.verticalCenter
                                    width: 26; height: 26
                                    source: host.iconSrc(alr.e.icon, 26)
                                    sourceSize: Qt.size(64, 64)
                                    fillMode: Image.PreserveAspectFit
                                    smooth: true
                                    layer.enabled: Theme.iconStyle === "tinted" && String(Theme.iconTintShaderUrl) !== ""
                                    layer.smooth: true
                                    layer.effect: ShaderEffect {
                                        property color tintColor: Theme.accent
                                        property real darkTheme: Theme.dark ? 1.0 : 0.0
                                        property real pressed: 0.0
                                        fragmentShader: Theme.iconTintShaderUrl
                                    }
                                }
                                Text {
                                    x: 48; anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 170
                                    elide: Text.ElideRight
                                    text: alr.e.name
                                    color: alr.sel ? "white" : barPal.fg
                                    font.family: host.fontForWeight(Font.Normal, barPal.fam); font.pixelSize: 14
                                }
                                Text {
                                    anchors.right: parent.right; anchors.rightMargin: 14
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: alr.modelData.cat
                                    color: alr.sel ? Qt.rgba(1, 1, 1, 0.78) : barPal.fg3
                                    font.family: host.fontForWeight(Font.Normal, barPal.fam); font.pixelSize: 12
                                }
                                MouseArea {
                                    id: alMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onEntered: spot.appsHoverName = alr.e.name
                                    onExited: if (spot.appsHoverName === alr.e.name) spot.appsHoverName = ""
                                    onClicked: { panel.pop = ""; host.launchApp(alr.e); }
                                }
                            }
                        }
                    }

                    ModeBody {
                        id: actionsBody
                        modeId: "actions"
                        currentMode: panel.spMode
                        reduceMotion: host.reduceMotion

                        readonly property var allItems: active ? panel.spResults : []
                        readonly property var filteredItems: spot.actionsTab === "all"
                            ? allItems
                            : allItems.filter(r => r && (r.confirm === true || r.glyph === "lock" || r.glyph === "moon"))
                        readonly property int rowH: 52
                        readonly property real preferredHeight: Math.max(240, Math.min(500, 54 + 44 + 30 + filteredItems.length * rowH + 14))

                        function badgeColor(glyph) {
                            return ({
                                lock: "#5856D6", moon: "#5E5CE6", gear: "#636366",
                                logout: "#FF9F0A", restart: "#30B0C7", power: "#FF453A"
                            })[glyph] || host.accent;
                        }
                        function rowCategory(item) {
                            if (!item) return I18n.tr("Action");
                            if (item.glyph === "gear") return I18n.tr("System Settings");
                            if (item.confirm === true || item.glyph === "lock" || item.glyph === "moon") return I18n.tr("Session");
                            return item.sub || I18n.tr("System");
                        }

                        Row {
                            id: actionTabs
                            x: 16; y: 10
                            width: parent.width - 32
                            height: 28
                            spacing: 8
                            Repeater {
                                model: [
                                    { id: "all", label: I18n.tr("Suggestions") },
                                    { id: "system", label: I18n.tr("System") }
                                ]
                                delegate: FilterPill {
                                    required property var modelData
                                    label: modelData.label
                                    active: spot.actionsTab === modelData.id
                                    darkMode: host.panelDarkMode
                                    reduceMotion: host.reduceMotion
                                    fgColor: barPal.fg
                                    fontFamily: host.fontForWeight(active ? Font.Medium : Font.Normal, barPal.fam)
                                    width: Math.floor((actionTabs.width - 8) / 2)
                                    height: 28
                                    onTriggered: { spot.actionsTab = modelData.id; panel.spSel = 0; modeInput.forceActiveFocus(); }
                                }
                            }
                        }

                        SectionHeader {
                            y: 46
                            title: panel.spQuery.trim() !== "" ? I18n.tr("Results")
                                : (spot.actionsTab === "system" ? I18n.tr("System") : I18n.tr("Suggestions"))
                            fgColor: barPal.fg
                            sepColor: barPal.sep
                            fontFamily: host.fontForWeight(Font.DemiBold, barPal.fam)
                        }

                        ListView {
                            id: actionsListView
                            x: 10; y: 78
                            width: parent.width - 20
                            height: Math.max(0, parent.height - 86)
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            model: actionsBody.filteredItems
                            delegate: Item {
                                id: ar
                                required property var modelData
                                required property int index
                                readonly property bool sel: index === Math.min(panel.spSel, actionsBody.filteredItems.length - 1)
                                readonly property bool armedNow: modelData && modelData.confirm === true && panel.armed === modelData.title
                                width: ListView.view.width
                                height: actionsBody.rowH

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.topMargin: 2; anchors.bottomMargin: 2
                                    radius: 12
                                    color: ar.armedNow ? "#FF453A" : host.accent
                                    opacity: ar.sel ? 1 : 0
                                    Behavior on opacity { NumberAnimation { duration: host.reduceMotion ? 0 : Theme.fast } }
                                    Behavior on color { ColorAnimation { duration: host.reduceMotion ? 0 : Theme.fast } }
                                }
                                Rectangle {
                                    x: 12; anchors.verticalCenter: parent.verticalCenter
                                    width: 32; height: 32; radius: 8
                                    color: ar.sel ? Qt.rgba(1, 1, 1, 0.22) : actionsBody.badgeColor(ar.modelData ? ar.modelData.glyph : "")
                                    BarGlyph {
                                        anchors.centerIn: parent
                                        width: 18; height: 18
                                        kind: (ar.modelData && ar.modelData.glyph) ? ar.modelData.glyph : "layers"
                                        color: "white"
                                    }
                                }
                                Text {
                                    x: 56; y: 8
                                    width: parent.width - 56 - actionKeyChip.width - 24
                                    elide: Text.ElideRight
                                    text: ar.armedNow ? I18n.tr("Press Return again to confirm") : (ar.modelData ? ar.modelData.title : "")
                                    color: ar.sel ? "white" : barPal.fg
                                    font.family: host.fontForWeight(Font.Medium, barPal.fam); font.pixelSize: 14; font.weight: Font.Medium
                                }
                                Text {
                                    x: 56; y: 28
                                    width: parent.width - 56 - actionKeyChip.width - 24
                                    elide: Text.ElideRight
                                    text: actionsBody.rowCategory(ar.modelData)
                                    color: ar.sel ? Qt.rgba(1, 1, 1, 0.78) : barPal.fg3
                                    font.family: host.fontForWeight(Font.Normal, barPal.fam); font.pixelSize: 12
                                }
                                KeyHintChip {
                                    id: actionKeyChip
                                    anchors.right: parent.right; anchors.rightMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    inverted: ar.sel
                                    darkMode: host.panelDarkMode
                                    fgColor: barPal.fg2
                                    fontFamily: host.fontForWeight(Font.Normal, barPal.fam)
                                    label: ar.armedNow ? I18n.tr("Confirm \u21B5")
                                        : (ar.modelData && ar.modelData.confirm === true ? I18n.tr("Confirm") : I18n.tr("\u21B5 Run"))
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onEntered: { if (panel.spSel !== ar.index) { panel.spHover = true; panel.spSel = ar.index; } }
                                    onClicked: {
                                        if (!ar.modelData) return;
                                        if (ar.modelData.confirm === true && panel.armed !== ar.modelData.title) { panel.armed = ar.modelData.title; return; }
                                        panel.pop = "";
                                        if (ar.modelData.run) ar.modelData.run();
                                    }
                                }
                            }
                        }

                        Text {
                            visible: actionsBody.filteredItems.length === 0
                            anchors.centerIn: actionsListView
                            text: I18n.tr("No Results")
                            color: barPal.fg2
                            font.family: host.fontForWeight(Font.Normal, barPal.fam); font.pixelSize: 14
                        }
                    }

                    ModeBody {
                        id: clipBody
                        modeId: "clip"
                        currentMode: panel.spMode
                        reduceMotion: host.reduceMotion

                        function filterLabel(id) {
                            return ({
                                text: I18n.tr("Text"), url: I18n.tr("Links"),
                                image: I18n.tr("Images"), color: I18n.tr("Colors")
                            })[id] || I18n.tr("All");
                        }

                        readonly property var rawItems: active ? panel.spResults : []
                        readonly property var filteredItems: spot.clipFilter === "all"
                            ? rawItems
                            : rawItems.filter(r => r && r.kind === spot.clipFilter)
                        readonly property int rowH: 54
                        readonly property int shown: Math.min(filteredItems.length, 7)
                        readonly property string emptyTitle: host.clipState === "missing" ? "Clipboard history isn't set up"
                            : (!host.clipHistory ? "Clipboard history is off"
                            : (host.clipLoading && host.clipEntries.length === 0 ? "Loading\u2026"
                            : ((panel.spQuery.trim() !== "" || spot.clipFilter !== "all") ? "No Results" : "Nothing copied yet")))
                        readonly property string emptySub: host.clipState === "missing" ? "Install cliphist and wl-clipboard, then open this tab again"
                            : (!host.clipHistory ? "Turn it on in System Settings \u2192 Menu Bar"
                            : (panel.spQuery.trim() === "" && spot.clipFilter === "all" && !host.clipLoading ? "Copy some text or an image and it will show up here" : ""))
                        readonly property real preferredHeight: 54 + 44 + (filteredItems.length > 0 ? shown * rowH + 14 : 130)

                        Row {
                            x: 16; y: 10
                            spacing: 8
                            Repeater {
                                model: ["all", "text", "url", "image", "color"]
                                delegate: FilterPill {
                                    required property string modelData
                                    label: clipBody.filterLabel(modelData)
                                    active: spot.clipFilter === modelData
                                    darkMode: host.panelDarkMode
                                    reduceMotion: host.reduceMotion
                                    fgColor: barPal.fg
                                    fontFamily: host.fontForWeight(active ? Font.Medium : Font.Normal, barPal.fam)
                                    onTriggered: { spot.clipFilter = modelData; panel.spSel = 0; modeInput.forceActiveFocus(); }
                                }
                            }
                        }

                        Rectangle {
                            x: 16; y: 44
                            width: parent.width - 32; height: 1
                            color: barPal.sep
                        }

                        ListView {
                            id: clipListView
                            x: 10; y: 48
                            width: parent.width - 20
                            height: Math.max(0, parent.height - 56)
                            visible: clipBody.filteredItems.length > 0
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            model: clipBody.filteredItems
                            delegate: Item {
                                id: cr
                                required property var modelData
                                required property int index
                                readonly property bool sel: index === Math.min(panel.spSel, clipBody.filteredItems.length - 1)
                                width: ListView.view.width
                                height: clipBody.rowH
                                Rectangle {
                                    anchors.fill: parent
                                    anchors.topMargin: 2; anchors.bottomMargin: 2
                                    radius: 12
                                    color: host.accent
                                    opacity: cr.sel ? 1 : 0
                                    Behavior on opacity { NumberAnimation { duration: host.reduceMotion ? 0 : Theme.fast } }
                                }
                                Item {
                                    x: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 34; height: 34
                                    Rectangle {
                                        visible: cr.modelData.kind === "text" || cr.modelData.kind === "url"
                                        anchors.fill: parent
                                        radius: 9
                                        color: cr.sel ? Qt.rgba(1, 1, 1, 0.22) : (host.panelDarkMode ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.06))
                                        BarGlyph {
                                            anchors.centerIn: parent
                                            width: 18; height: 18
                                            kind: cr.modelData.kind === "url" ? "link" : "doc"
                                            color: cr.sel ? "white" : barPal.fg2
                                        }
                                    }
                                    Rectangle {
                                        visible: cr.modelData.kind === "color"
                                        anchors.fill: parent
                                        radius: 9
                                        color: cr.modelData.kind === "color" ? cr.modelData.color : "transparent"
                                        border.width: 1; border.color: Qt.rgba(0, 0, 0, 0.25)
                                    }
                                    Item {
                                        visible: cr.modelData.kind === "image"
                                        anchors.fill: parent
                                        Rectangle { anchors.fill: parent; radius: 9; color: host.panelDarkMode ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.06) }
                                        Image {
                                            anchors.fill: parent
                                            source: cr.modelData.kind === "image" ? cr.modelData.thumb : ""
                                            sourceSize: Qt.size(72, 72)
                                            fillMode: Image.PreserveAspectCrop
                                            asynchronous: true
                                            layer.enabled: cr.modelData.kind === "image"
                                            layer.effect: MultiEffect {
                                                maskEnabled: true
                                                maskSource: thMask
                                                maskThresholdMin: 0.5
                                                maskSpreadAtMin: 1.0
                                            }
                                        }
                                        Item {
                                            id: thMask
                                            anchors.fill: parent
                                            visible: false
                                            layer.enabled: true
                                            Rectangle { anchors.fill: parent; radius: 9; color: "black" }
                                        }
                                    }
                                }
                                Text {
                                    x: 58; y: 8
                                    width: parent.width - 58 - (cr.sel ? clipHintChip.width + 24 : 18)
                                    elide: Text.ElideRight
                                    text: cr.modelData ? cr.modelData.title : ""
                                    color: cr.sel ? "white" : barPal.fg
                                    font.family: host.fontForWeight(Font.Medium, barPal.fam); font.pixelSize: 14; font.weight: Font.Medium
                                }
                                Text {
                                    x: 58; y: 29
                                    width: parent.width - 58 - (cr.sel ? clipHintChip.width + 24 : 18)
                                    elide: Text.ElideRight
                                    text: cr.modelData ? cr.modelData.sub : ""
                                    color: cr.sel ? Qt.rgba(1, 1, 1, 0.80) : barPal.fg3
                                    font.family: host.fontForWeight(Font.Normal, barPal.fam); font.pixelSize: 12
                                }
                                KeyHintChip {
                                    id: clipHintChip
                                    visible: cr.sel
                                    anchors.right: parent.right; anchors.rightMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    inverted: true
                                    darkMode: host.panelDarkMode
                                    fgColor: barPal.fg2
                                    fontFamily: host.fontForWeight(Font.Normal, barPal.fam)
                                    label: host.clipAutoPaste ? I18n.tr("\u21B5 Paste") : I18n.tr("\u21B5 Copy")
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    property point press: Qt.point(0, 0)
                                    property bool dragged: false
                                    onEntered: { if (panel.spSel !== cr.index) { panel.spHover = true; panel.spSel = cr.index; } }
                                    onPressed: mouse => { press = mapToItem(spotRoot, mouse.x, mouse.y); dragged = false; }
                                    onPositionChanged: mouse => {
                                        if (!pressed) return;
                                        const p = mapToItem(spotRoot, mouse.x, mouse.y);
                                        if (!dragged && Math.abs(p.x - press.x) + Math.abs(p.y - press.y) > 14) { dragged = true; clipGhost.start(cr.modelData); }
                                        if (dragged) { clipGhost.px = p.x; clipGhost.py = p.y; }
                                    }
                                    onReleased: mouse => {
                                        if (!dragged) return;
                                        const p = mapToItem(spotRoot, mouse.x, mouse.y);
                                        const out = p.x < spot.x || p.x > spot.x + spot.width || p.y < spot.y || p.y > spot.y + spot.height;
                                        clipGhost.drop(out);
                                    }
                                    onClicked: if (!dragged) {
                                        panel.pop = "";
                                        if (cr.modelData && cr.modelData.run) cr.modelData.run();
                                    }
                                }
                            }
                        }

                        Column {
                            visible: clipBody.filteredItems.length === 0
                            x: 20; y: 48
                            width: parent.width - 40
                            height: 120
                            spacing: 6
                            topPadding: 34
                            Text {
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                text: clipBody.emptyTitle
                                color: barPal.fg
                                font.family: host.fontForWeight(Font.Medium, barPal.fam); font.pixelSize: 15; font.weight: Font.Medium
                            }
                            Text {
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.WordWrap
                                text: clipBody.emptySub
                                color: barPal.fg2
                                font.family: host.fontForWeight(Font.Normal, barPal.fam); font.pixelSize: 12
                            }
                        }
                    }

                    EmojiBody {
                        id: emojiBody
                        modeId: "emoji"
                        currentMode: panel.spMode
                        reduceMotion: host.reduceMotion
                        items: active ? panel.spResults : []
                        selectedIndex: panel.spSel
                        category: panel.emCat
                        columns: panel.emCols
                        query: panel.spQuery
                        emojiFont: host.emojiFont
                        textFont: host.fontForWeight(Font.Normal, barPal.fam)
                        accentColor: host.accent
                        fgColor: barPal.fg
                        fg2Color: barPal.fg2
                        fg3Color: barPal.fg3
                        sepColor: barPal.sep
                        darkMode: host.panelDarkMode
                        emptyText: panel.spQuery.trim() !== "" ? I18n.tr("No Results") : I18n.tr("No recently used emoji")
                        hintLabel: host.clipAutoPaste ? I18n.tr("\u21B5 Insert") : I18n.tr("\u21B5 Copy")
                        onCategorySelected: function (cat) {
                            modeInput.text = "";
                            panel.emCat = cat;
                            panel.spSel = 0;
                            modeInput.forceActiveFocus();
                        }
                        onItemHovered: function (idx) {
                            if (panel.spSel !== idx) {
                                panel.spHover = true;
                                panel.spSel = idx;
                            }
                        }
                        onItemPicked: function (entry) {
                            panel.pop = "";
                            host.emojiPick(entry);
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    z: 8
                    visible: spot.appsMenu || spot.appsCtxEntry !== null || panel.clipMenu
                    onClicked: { spot.appsMenu = false; spot.appsCtxEntry = null; panel.clipMenu = false; }
                }

                OverlayPopover {
                    visible: panel.spMode === "apps" && spot.appsMenu
                    darkMode: host.panelDarkMode
                    x: parent.width - width - 14; y: 48
                    width: 152; height: 92
                    Text {
                        x: 10; height: 20
                        verticalAlignment: Text.AlignVCenter
                        text: I18n.tr("View")
                        color: barPal.fg3
                        font.family: host.fontForWeight(Font.DemiBold, barPal.fam); font.pixelSize: 11; font.weight: Font.DemiBold
                    }
                    Repeater {
                        model: [
                            { list: false, label: I18n.tr("Grid") },
                            { list: true, label: I18n.tr("List") }
                        ]
                        delegate: OverlayMenuItem {
                            required property var modelData
                            label: modelData.label
                            checked: spot.appsListView === modelData.list
                            accentColor: host.accent
                            fgColor: barPal.fg
                            fontFamily: host.fontForWeight(Font.Normal, barPal.fam)
                            onTriggered: { spot.appsListView = modelData.list; spot.appsMenu = false; }
                        }
                    }
                }

                OverlayPopover {
                    id: appsCtxPop
                    visible: panel.spMode === "apps" && spot.appsCtxEntry !== null
                    darkMode: host.panelDarkMode
                    x: spot.appsCtxX; y: spot.appsCtxY
                    width: 164; height: 68
                    readonly property bool isPinned: {
                        void (spotWin.dock ? spotWin.dock.pinned : null);
                        return !!(spot.appsCtxEntry && spotWin.dock && spotWin.dock.isPinned(spot.appsCtxEntry.id));
                    }
                    Repeater {
                        model: ["open", "pin"]
                        delegate: OverlayMenuItem {
                            required property string modelData
                            height: 27
                            textX: 10
                            accentColor: host.accent
                            fgColor: barPal.fg
                            fontFamily: host.fontForWeight(Font.Normal, barPal.fam)
                            label: modelData === "open" ? I18n.tr("Open")
                                : (appsCtxPop.isPinned ? I18n.tr("Remove from Dock") : I18n.tr("Pin to Dock"))
                            onTriggered: {
                                const e = spot.appsCtxEntry;
                                spot.appsCtxEntry = null;
                                if (!e) return;
                                if (modelData === "open") { panel.pop = ""; host.launchApp(e); }
                                else if (spotWin.dock) spotWin.dock.togglePin(e);
                            }
                        }
                    }
                }

                OverlayPopover {
                    visible: panel.spMode === "clip" && panel.clipMenu
                    darkMode: host.panelDarkMode
                    x: parent.width - width - 14; y: 48
                    width: 230; height: 3 * 34 + 12
                    spacing: 0
                    Repeater {
                        model: ["auto", "del", "clear"]
                        delegate: OverlayMenuItem {
                            required property string modelData
                            readonly property bool armedNow: modelData === "clear" && panel.armed === "clipclear"
                            height: 34
                            checkX: 10
                            textX: 32
                            checked: modelData === "auto" && host.clipAutoPaste
                            destructive: modelData === "clear"
                            armed: armedNow
                            accentColor: host.accent
                            fgColor: barPal.fg
                            fontFamily: host.fontForWeight(Font.Normal, barPal.fam)
                            label: modelData === "auto" ? I18n.tr("Paste Automatically")
                                : (modelData === "del" ? I18n.tr("Delete Selected")
                                : (armedNow ? I18n.tr("Click again to confirm") : I18n.tr("Clear History")))
                            onTriggered: {
                                if (modelData === "auto") ClipboardService.setAutoPaste(!ClipboardService.clipAutoPaste);
                                else if (modelData === "del") {
                                    const list = clipBody.filteredItems;
                                    if (list.length > 0) host.clipDelete(list[Math.min(panel.spSel, list.length - 1)]);
                                    panel.clipMenu = false;
                                } else {
                                    if (panel.armed === "clipclear") { panel.armed = ""; host.clipClear(); panel.clipMenu = false; }
                                    else panel.armed = "clipclear";
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
