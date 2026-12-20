import QtQuick
import QtQuick.Effects
import UI
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import Lerp.Core
import "BarLayout.js" as BarLayout

Rectangle {
    id: barBg
    required property var host
    required property var panel
    required property var barPal
    required property var pluginHost
    required property var screenInfo
    required property var screenBar
    readonly property int barH: host.barHFor(screenInfo)
    readonly property real barWidgetScale: host.barWidgetScaleFor(screenInfo)
    visible: host.barEnabled
    z: 20
    x: 0; y: 0
    width: parent ? parent.width : panel.width
    height: barBg.barH
    color: "transparent"
    MouseArea { anchors.fill: parent; onClicked: panel.pop = "" }

    function wifiAnchorX() {
        return wifiBtn.visible ? wifiBtn.mapToItem(barBg, 0, 0).x : -1;
    }

    Binding {
        target: barBg.panel
        property: "stripRef"
        value: barBg
    }

    component TonePlate: Rectangle {
        required property Item target
        visible: barBg.mixed && target.width > 0
        x: target.x - 4
        y: (barBg.height - 22) / 2
        width: target.width + 8
        height: 22
        radius: 7
        color: Qt.rgba(0, 0, 0, 0.32)
    }

    component PluginSlot: Row {
        required property var widgets
        spacing: 2
        height: 30
        visible: Array.isArray(widgets) && widgets.length > 0
        Repeater {
            model: widgets
            delegate: PluginLoader {
                required property var modelData
                descriptor: modelData
                host: pluginHost
                anchorScreen: barBg.screenInfo
                height: 30
            }
        }
    }

    component BarBtn: Item {
        id: btn
        property bool shown: true
        property real btnWidth: 28
        property bool active: false
        property string label: ""
        property color pillColor: active ? host.accent : (btnMa.containsMouse ? barPal.hover : "transparent")
        property int acceptedButtons: Qt.LeftButton
        property alias hovered: btnMa.containsMouse
        signal activated()
        signal rightActivated()
        signal wheeled(int deltaY)
        function activate() { activated(); }
        visible: shown
        width: shown ? btnWidth : 0
        height: 30
        Accessible.role: Accessible.Button
        Accessible.name: label
        Accessible.focusable: true
        Accessible.onPressAction: activate()
        Rectangle {
            anchors.centerIn: parent
            width: parent.width - 2; height: 24; radius: 12
            color: btn.pillColor
        }
        MouseArea {
            id: btnMa
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: btn.acceptedButtons
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) btn.rightActivated();
                else btn.activate();
            }
            onWheel: wheel => btn.wheeled(wheel.angleDelta.y)
        }
    }

    // Workspace switcher. Its place follows host.workspacesPosition; only the instance for that
    // place is shown.
    component WsIndicator: Item {
        id: wsBox
        property bool shown: false
        visible: shown && barBg.screenBar.widgetEnabled("workspaces")
        readonly property int margin: 5
        readonly property int dotW: 11
        readonly property int activeW: 23
        readonly property int gap: 5
        readonly property int wsCount: barBg.host.wsIds.length
        height: 30
        width: visible && wsCount > 0 ? (wsCount * dotW + Math.max(0, wsCount - 1) * gap + (activeW - dotW) + margin * 2) : 0

        Row {
            id: wsRow
            anchors.left: parent.left
            anchors.leftMargin: wsBox.margin
            anchors.verticalCenter: parent.verticalCenter
            height: wsBox.dotW
            spacing: wsBox.gap
            readonly property var mon: Hyprland.monitorFor(barBg.screenInfo)
            readonly property int activeId: mon && mon.activeWorkspace ? mon.activeWorkspace.id : (Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1)
            Repeater {
                model: barBg.host.wsIds.length
                delegate: Item {
                    id: wsi
                    required property int index
                    readonly property int wsId: index + 1
                    readonly property bool cur: wsRow.activeId === wsId
                    width: cur ? wsBox.activeW : wsBox.dotW
                    height: wsBox.dotW
                    Accessible.role: Accessible.Button
                    Accessible.name: I18n.tr("Workspace ") + wsId
                    Accessible.checkable: true
                    Accessible.checked: wsi.cur
                    Accessible.focusable: true
                    Accessible.onPressAction: { barBg.panel.pop = ""; barBg.host.hlWorkspace("" + wsi.wsId); }
                    Behavior on width { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
                    Rectangle {
                        visible: opacity > 0.001
                        anchors.fill: parent
                        anchors.margins: -3
                        radius: height / 2
                        color: barBg.barPal.workspaceTrack
                        opacity: wsMa.containsMouse ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
                    }
                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: wsi.cur ? barBg.barPal.workspaceActive : barBg.barPal.workspaceInactive
                        Behavior on color { ColorAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
                    }
                    MouseArea {
                        id: wsMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: barBg.wsTipItem.hoverAt(wsi.wsId, wsi.mapToItem(barBg, 0, 0).x + wsi.width / 2)
                        onExited: barBg.wsTipItem.clear()
                        onClicked: { barBg.wsTipItem.clear(); barBg.panel.pop = ""; barBg.host.hlWorkspace("" + wsi.wsId); }
                    }
                }
            }
        }

        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            property real accumY: 0
            property double lastStepMs: 0
            onWheel: event => {
                var now = Date.now();
                if (now - lastStepMs > 400) accumY = 0;
                accumY += event.angleDelta.y;
                if (Math.abs(accumY) < 120 || now - lastStepMs < 150) return;
                barBg.host.hlWorkspace(accumY > 0 ? "e-1" : "e+1");
                accumY = 0;
                lastStepMs = now;
            }
        }
    }

    readonly property real leftNatural: leftRow.implicitWidth * barBg.barWidgetScale
    readonly property real centerNatural: centerRow.implicitWidth * barBg.barWidgetScale
    readonly property real rightNatural: rightRow.implicitWidth * barBg.barWidgetScale
    readonly property var fit: BarLayout.fit(width, leftNatural, centerNatural, rightNatural)

    readonly property string screenName: screenInfo ? screenInfo.name : ""
    readonly property bool mixed: host.barMixedFor(screenName)

    readonly property var visibleTitles: host.menuTitles.filter(function (item) {
        return item.id === "system" ? screenBar.widgetEnabled("systemMenu")
            : item.id === "app" ? (screenBar.widgetEnabled("workspaces") || screenBar.widgetEnabled("appMenus"))
            : screenBar.widgetEnabled("appMenus");
    })
    readonly property var rightWidgets: Plugins.barWidgetsFor("right") || []
    readonly property int clockAt: {
        var w = rightWidgets;
        for (var i = 0; i < w.length; i++) if (w[i] && (w[i].id === "lerp.clock" || w[i].pluginId === "lerp.clock")) return i;
        return w.length;
    }

    function menuName(item) {
        return item && item.modelData && item.modelData.label ? barBg.titleText(item.modelData) : I18n.tr("Menu");
    }
    // App-provided menu titles (File, Edit, ...) arrive localized already.
    function titleText(title) {
        return title.item ? title.label : I18n.tr(title.label);
    }
    function titleMarkup(title) {
        var s = titleText(title);
        var i = title.item && panel.menuKbMode ? title.mnemonicIndex : -1;
        function esc(x) { return x.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;"); }
        if (i === undefined || i < 0 || i >= s.length) return esc(s);
        return esc(s.slice(0, i)) + "<u>" + esc(s.charAt(i)) + "</u>" + esc(s.slice(i + 1));
    }
    function menuTitleX(id) {
        for (var i = 0; i < leftRow.children.length; i++) {
            var child = leftRow.children[i];
            if (child.modelData && child.modelData.id === id) return child.mapToItem(barBg, 0, 0).x;
        }
        return -1;
    }
    function trayName(item) {
        var d = item ? (item.trayItem || item.modelData) : null;
        return d ? (d.tooltipTitle || d.title || d.id || I18n.tr("Tray item")) : I18n.tr("Tray item");
    }

    TonePlate { id: leftPlate; target: leftClip }
    TonePlate { id: centerPlate; target: centerClip }
    TonePlate { id: rightPlate; target: rightClip }

    readonly property Item wsTipItem: wsTip
    WorkspaceTip {
        id: wsTip
        barPal: barBg.barPal
        labelY: barBg.height + 2
    }

    Component {
        id: menuTitleDelegate
        Item {
            id: mt
            required property var modelData
            // Also lit while the Help search shows an item in this menu.
            readonly property bool open: panel.pop === modelData.id || panel.helpShowcaseTop === modelData.id
            readonly property bool activeApp: modelData.id === "app"
            width: modelData.id === "system" ? 40 : (tl.implicitWidth + 20 + (activeApp && screenBar.widgetEnabled("workspaces") ? wsBox.width : 0))
            height: 30
            Accessible.role: Accessible.MenuItem
            Accessible.name: barBg.menuName(mt)
            Accessible.focusable: true
            Accessible.onPressAction: mt.activate()
            function activate() {
                panel.openPop(modelData.id, mt.mapToItem(barBg, 0, 0).x);
            }
            Rectangle {
                visible: mt.open
                anchors.verticalCenter: parent.verticalCenter
                x: 1
                width: (mt.activeApp && wsBox.visible ? tl.implicitWidth + 20 : parent.width) - 2
                height: 24
                radius: 12
                color: host.accent
            }
            BarGlyph {
                visible: mt.modelData.id === "system" && screenBar.barLogoMode === "arch"
                anchors.centerIn: parent
                width: 15; height: 15
                kind: "arch"
                color: mt.open ? "#FFFFFF" : barPal.fg
            }
            Image {
                visible: mt.modelData.id === "system" && screenBar.barLogoMode === "lerp"
                anchors.centerIn: parent
                width: 15; height: 15
                source: (mt.open || barPal.dark) ? Qt.resolvedUrl("../lerp-logo-white.svg") : Qt.resolvedUrl("../lerp-logo-black.svg")
                sourceSize: Qt.size(128, 160)
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
            }
            Image {
                id: customBarLogo
                visible: mt.modelData.id === "system" && screenBar.barLogoMode === "custom" && screenBar.barCustomLogoUrl !== ""
                anchors.centerIn: parent
                width: 17; height: 17
                source: screenBar.barCustomLogoUrl
                sourceSize: Qt.size(64, 64)
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
            }
            BarGlyph {
                visible: mt.modelData.id === "system" && screenBar.barLogoMode === "custom"
                         && (screenBar.barCustomLogoUrl === "" || customBarLogo.status === Image.Error)
                anchors.centerIn: parent
                width: 15; height: 15
                kind: "arch"
                color: mt.open ? "#FFFFFF" : barPal.fg
            }
            Text {
                id: tl
                visible: mt.modelData.id !== "system"
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: -wsBox.width / 2
                textFormat: Text.StyledText
                text: barBg.titleMarkup(mt.modelData)
                color: mt.open ? "#FFFFFF" : barPal.fg
                font.family: host.fontForWeight(mt.activeApp ? Font.Bold : Font.Normal, host.fontFamily)
                font.pixelSize: 13
                font.weight: mt.activeApp ? Font.Bold : Font.Normal
                renderType: Text.NativeRendering
            }
            WsIndicator {
                id: wsBox
                shown: mt.activeApp && barBg.host.workspacesPosition === "app"
                x: mt.width - width
                anchors.verticalCenter: parent.verticalCenter
            }
            MouseArea {
                anchors.fill: parent
                anchors.rightMargin: wsBox.width
                hoverEnabled: true
                onClicked: mt.activate()
                onEntered: panel.hoverPop(mt.modelData.id, mt.mapToItem(barBg, 0, 0).x)
            }
        }
    }

    Item {
        id: leftClip
        x: 8
        width: barBg.fit.left
        height: 30
        anchors.verticalCenter: parent.verticalCenter
        clip: barBg.fit.clip.left
        Row {
            id: leftRow
            x: 0
            height: 30
            transformOrigin: Item.Left
            scale: barBg.barWidgetScale
            Repeater {
                model: barBg.visibleTitles.filter(function (item) { return item.id === "system"; })
                delegate: menuTitleDelegate
            }
            WsIndicator { shown: barBg.host.workspacesPosition === "left" }
            Repeater {
                model: barBg.visibleTitles.filter(function (item) { return item.id !== "system"; })
                delegate: menuTitleDelegate
            }
            PluginSlot { id: leftPluginBarWidgets; widgets: Plugins.barWidgetsFor("left") }
        }
    }

    Item {
        id: centerClip
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        width: barBg.fit.center
        height: 30
        clip: barBg.fit.clip.center
        Row {
            id: centerRow
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            height: 30
            transformOrigin: Item.Center
            scale: barBg.barWidgetScale
            spacing: 2

            PluginSlot { id: centerBeginBarWidgets; widgets: Plugins.barWidgetsFor("centerBegin") }
            PluginSlot { id: centerBarWidgets; widgets: Plugins.barWidgetsFor("center") }
            PluginSlot { id: centerEndBarWidgets; widgets: Plugins.barWidgetsFor("centerEnd") }
        }
    }

    Item {
        id: rightClip
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        width: barBg.fit.right
        height: 30
        clip: barBg.fit.clip.right
        Item {
            id: rightRow
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: 30
            width: implicitWidth
            transformOrigin: Item.Right
            scale: barBg.barWidgetScale

            readonly property int itemSpacing: 4
            readonly property var slotOrder: (host && host.barRightOrder && host.barRightOrder.length > 0)
                ? ["wsStatus"].concat(host.barRightOrder)
                : ["wsStatus", "tray", "rightBeginPlugins", "bluetooth", "volume", "keyboard", "ime", "recording", "battery", "wifi", "search", "controlCenter", "rightPlugins", "privacy"]

            function slotFor(key) {
                switch (key) {
                case "wsStatus": return wsStatusBox;
                case "tray": return trayRow;
                case "rightBeginPlugins": return rightBeginBarWidgets;
                case "bluetooth": return btBtn;
                case "volume": return volBtn;
                case "keyboard": return kbBtn;
                case "ime": return imeBtn;
                case "recording": return recBtn;
                case "battery": return batBtn;
                case "wifi": return wifiBtn;
                case "search": return searchBtn;
                case "controlCenter": return ccBtn;
                case "rightPlugins": return rightPluginsSlot;
                case "privacy": return privacyDotsBox;
                default: return null;
                }
            }

            function relayout() {
                var cx = 0;
                var first = true;
                var list = rightRow.slotOrder;
                for (var i = 0; i < list.length; i++) {
                    var item = rightRow.slotFor(list[i]);
                    if (!item || !item.visible) continue;
                    var w = item.width > 0 ? item.width : item.implicitWidth;
                    if (w <= 0) continue;
                    if (!first) cx += rightRow.itemSpacing;
                    item.x = cx;
                    cx += w;
                    first = false;
                }
                rightRow.implicitWidth = cx;
            }

            readonly property real _measureSum: (
                (wsStatusBox.visible ? wsStatusBox.width : 0)
                + (trayRow.visible ? trayRow.implicitWidth : 0)
                + (rightBeginBarWidgets.visible ? rightBeginBarWidgets.implicitWidth : 0)
                + (btBtn.visible ? btBtn.width : 0)
                + (volBtn.visible ? volBtn.width : 0)
                + (kbBtn.visible ? kbBtn.width : 0)
                + (imeBtn.visible ? imeBtn.width : 0)
                + (recBtn.visible ? recBtn.width : 0)
                + (batBtn.visible ? batBtn.width : 0)
                + (wifiBtn.visible ? wifiBtn.width : 0)
                + (searchBtn.visible ? searchBtn.width : 0)
                + (ccBtn.visible ? ccBtn.width : 0)
                + (rightPluginsSlot.visible ? rightPluginsSlot.implicitWidth : 0)
                + (privacyDotsBox.visible ? privacyDotsBox.width : 0)
            )
            on_MeasureSumChanged: Qt.callLater(rightRow.relayout)
            onSlotOrderChanged: Qt.callLater(rightRow.relayout)
            Component.onCompleted: rightRow.relayout()

            WsIndicator { id: wsStatusBox; shown: barBg.host.workspacesPosition === "status" }

            Item {
                id: trayRow
                readonly property int slotWidth: 26
                readonly property int slotSpacing: 4
                readonly property int slotStride: slotWidth + slotSpacing
                readonly property var entries: screenBar.showTray
                    ? host.trayEntries((SystemTray.items && SystemTray.items.values) ? SystemTray.items.values : [], false)
                    : []
                readonly property var sortedKeys: host.sortTrayKeys(entries)
                property string draggingKey: ""
                property real dragX: 0
                property var dragOrder: []
                readonly property var effectiveOrder: draggingKey !== "" ? dragOrder : sortedKeys

                height: 30
                implicitWidth: entries.length > 0 ? (entries.length * slotStride - slotSpacing) : 0
                width: implicitWidth
                visible: screenBar.showTray && entries.length > 0

                function slotIndexOf(key) {
                    var idx = effectiveOrder.indexOf(key);
                    return idx >= 0 ? idx : 0;
                }
                function beginDrag(key, initialX) {
                    dragOrder = sortedKeys.slice();
                    dragX = initialX;
                    draggingKey = key;
                }
                function updateDrag(nextX) {
                    if (draggingKey === "") return;
                    dragX = nextX;
                    if (dragOrder.length < 2) return;
                    var targetIdx = Math.max(0, Math.min(dragOrder.length - 1, Math.round(nextX / slotStride)));
                    var curIdx = dragOrder.indexOf(draggingKey);
                    if (curIdx >= 0 && targetIdx !== curIdx) {
                        var next = dragOrder.slice();
                        next.splice(curIdx, 1);
                        next.splice(targetIdx, 0, draggingKey);
                        dragOrder = next;
                    }
                }
                function finishDrag(commit) {
                    var committed = commit && dragOrder.length > 0 ? dragOrder.slice() : null;
                    draggingKey = "";
                    dragOrder = [];
                    if (committed) host.setBarTrayOrder(host.mergeTrayOrder(committed));
                }
                onEntriesChanged: {
                    if (draggingKey !== "") {
                        var stillHere = false;
                        for (var i = 0; i < entries.length; i++) {
                            if (entries[i].key === draggingKey) { stillHere = true; break; }
                        }
                        if (!stillHere) finishDrag(false);
                    }
                }

                Repeater {
                    id: trayRep
                    model: trayRow.entries
                    delegate: Item {
                        id: tray
                        required property var modelData
                        readonly property string trayKey: modelData.key
                        readonly property var trayItem: modelData.item
                        readonly property string rawIcon: String(trayItem ? (trayItem.icon || "") : "")
                        readonly property bool maskable: rawIcon.indexOf("image://icon/") === 0 && rawIcon.indexOf("?") < 0
                        readonly property int slotIndex: trayRow.slotIndexOf(trayKey)
                        readonly property bool isDragged: trayRow.draggingKey === trayKey

                        width: trayRow.slotWidth
                        height: 30
                        z: isDragged ? 20 : 1
                        x: isDragged ? trayRow.dragX : (slotIndex * trayRow.slotStride)
                        Behavior on x {
                            enabled: !tray.isDragged && !host.reduceMotion
                            NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic }
                        }

                        Accessible.role: Accessible.Button
                        Accessible.name: barBg.trayName(tray)
                        Accessible.focusable: true
                        Accessible.onPressAction: tray.activate()
                        function activate() {
                            if (!tray.trayItem) return;
                            var p = tray.mapToItem(barBg, 0, 0);
                            if (tray.trayItem.onlyMenu) panel.openTray(tray.trayItem, p.x);
                            else tray.trayItem.activate();
                        }

                        Item {
                            anchors.fill: parent
                            scale: tray.isDragged ? 1.08 : 1.0
                            Behavior on scale {
                                enabled: !host.reduceMotion
                                NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic }
                            }

                            Rectangle {
                                anchors.centerIn: parent
                                width: parent.width - 2
                                height: parent.height - 6
                                radius: height / 2
                                color: (tray.isDragged
                                        || (trayRow.draggingKey === "" && ((panel.pop === "tray" && panel.trayItem === tray.trayItem) || trayMa.containsMouse)))
                                    ? barPal.hover
                                    : "transparent"
                            }
                            // bar.trayIconStyle "wacos": every icon in the bar's text colour (TrayMonoIcon).
                            TrayMonoIcon {
                                visible: host.trayIconStyle === "wacos"
                                anchors.centerIn: parent
                                source: visible && tray.trayItem ? Icons.resolve(tray.trayItem.icon, 16) : ""
                                ink: barPal.fg
                                dark: barPal.dark
                            }
                            Image {
                                visible: host.trayIconStyle !== "wacos"
                                anchors.centerIn: parent
                                width: 16; height: 16
                                source: tray.trayItem ? Icons.resolve(tray.trayItem.icon, 16) : ""
                                sourceSize: Qt.size(32, 32)
                                cache: tray.rawIcon.indexOf("image://qsimage/") !== 0
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                layer.enabled: tray.maskable
                                layer.effect: MultiEffect {
                                    brightness: barPal.dark ? 0.35 : 0
                                    colorization: 1
                                    colorizationColor: barPal.fg
                                }
                            }
                        }

                        MouseArea {
                            id: trayMa
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            preventStealing: movedBeyondThreshold
                            cursorShape: tray.isDragged ? Qt.ClosedHandCursor : Qt.ArrowCursor

                            property bool dragCandidate: false
                            property bool movedBeyondThreshold: false
                            property bool suppressNextClick: false
                            property real pressRowX: 0
                            property real startItemX: 0

                            onPressed: mouse => {
                                suppressNextClick = false;
                                if (mouse.button === Qt.LeftButton && trayRow.entries.length > 1) {
                                    dragCandidate = true;
                                    movedBeyondThreshold = false;
                                    pressRowX = trayMa.mapToItem(trayRow, mouse.x, 0).x;
                                    startItemX = tray.slotIndex * trayRow.slotStride;
                                } else {
                                    dragCandidate = false;
                                    movedBeyondThreshold = false;
                                }
                            }
                            onPositionChanged: mouse => {
                                if (!dragCandidate) return;
                                var curRowX = trayMa.mapToItem(trayRow, mouse.x, 0).x;
                                var dx = curRowX - pressRowX;
                                if (!movedBeyondThreshold && Math.abs(dx) > 6) {
                                    movedBeyondThreshold = true;
                                    suppressNextClick = true;
                                    if (panel.pop === "tray") panel.pop = "";
                                    trayRow.beginDrag(tray.trayKey, startItemX);
                                }
                                if (movedBeyondThreshold) {
                                    var maxX = Math.max(0, (trayRow.entries.length - 1) * trayRow.slotStride);
                                    var nextX = Math.max(0, Math.min(maxX, startItemX + dx));
                                    trayRow.updateDrag(nextX);
                                }
                            }
                            onReleased: {
                                if (movedBeyondThreshold) trayRow.finishDrag(true);
                                dragCandidate = false;
                                movedBeyondThreshold = false;
                            }
                            onCanceled: {
                                if (movedBeyondThreshold) trayRow.finishDrag(false);
                                dragCandidate = false;
                                movedBeyondThreshold = false;
                                suppressNextClick = false;
                            }
                            onClicked: mouse => {
                                if (suppressNextClick) {
                                    suppressNextClick = false;
                                    return;
                                }
                                if (!tray.trayItem) return;
                                var p = tray.mapToItem(barBg, 0, 0);
                                if (mouse.button === Qt.RightButton || (mouse.button === Qt.LeftButton && tray.trayItem.onlyMenu))
                                    panel.openTray(tray.trayItem, p.x);
                                else if (mouse.button === Qt.MiddleButton)
                                    tray.trayItem.secondaryActivate();
                                else
                                    tray.trayItem.activate();
                            }
                        }
                    }
                }
            }

            PluginSlot { id: rightBeginBarWidgets; widgets: Plugins.barWidgetsFor("rightBegin") }

            BarBtn {
                id: btBtn
                shown: host.btPresent && screenBar.widgetEnabled("bluetooth")
                btnWidth: 30
                active: panel.pop === "bt"
                label: I18n.tr("Bluetooth")
                onActivated: panel.openPop("bt", btBtn.mapToItem(barBg, 0, 0).x)
                BarGlyph { anchors.centerIn: parent; width: 16; height: 16; kind: "bluetooth"; flag: !host.btOn; color: btBtn.active ? "#FFFFFF" : (host.btOn ? barPal.fg : barPal.fg2) }
            }
            BarBtn {
                id: volBtn
                shown: screenBar.widgetEnabled("volume")
                btnWidth: 34
                active: panel.pop === "vol"
                label: I18n.tr("Volume")
                onActivated: panel.openPop("vol", volBtn.mapToItem(barBg, 0, 0).x + volBtn.width / 2)
                onWheeled: dy => host.setVolume(host.volume + (dy > 0 ? 0.03 : -0.03))
                BarGlyph { anchors.centerIn: parent; width: 18; height: 18; kind: "speaker"; level: host.volLevel; color: volBtn.active ? "#FFFFFF" : barPal.fg }
            }
            BarBtn {
                id: kbBtn
                shown: screenBar.widgetEnabled("keyboard") && host.kbLayouts.length !== 1
                btnWidth: 34
                active: panel.pop === "kb"
                label: I18n.tr("Keyboard layout")
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onActivated: host.cycleKeyboardLayout(1)
                onRightActivated: panel.openPop("kb", kbBtn.mapToItem(barBg, 0, 0).x + kbBtn.width / 2)
                onWheeled: dy => host.cycleKeyboardLayout(dy > 0 ? -1 : 1)
                Text {
                    anchors.centerIn: parent
                    text: host.keyboardLayout
                    color: barPal.fg
                    font.family: host.fontForWeight(Font.DemiBold, barPal.fam)
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }
            }
            ImeIndicator { id: imeBtn; host: barBg.host; panel: barBg.panel; barBg: barBg; barPal: barBg.barPal }
            BarBtn {
                id: recBtn
                shown: host.recording
                btnWidth: 36
                label: I18n.tr("Stop recording")
                pillColor: hovered
                    ? (barPal.dark ? Qt.rgba(1, 1, 1, 0.30) : Qt.rgba(0, 0, 0, 0.20))
                    : (barPal.dark ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(0, 0, 0, 0.14))
                onActivated: host.toggleRecording()
                BarGlyph { anchors.centerIn: parent; width: 15; height: 15; kind: "stoprec"; color: barPal.fg }
            }
            BarBtn {
                id: batBtn
                shown: host.hasBattery
                btnWidth: batWrap.width + 10
                label: I18n.tr("Battery") + " " + host.batPct + "%"
                onActivated: panel.openPop("cc", 0)
                Row {
                    id: batWrap
                    anchors.centerIn: parent
                    spacing: 2
                    Item {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 28; height: 13
                        Rectangle {
                            id: bbody
                            width: 25; height: 13; radius: 4
                            color: barPal.dark ? Qt.rgba(1, 1, 1, 0.32) : Qt.rgba(0, 0, 0, 0.22)
                            clip: true
                            Rectangle {
                                x: 0; y: 0
                                width: Math.max(0, parent.width * Math.min(1, host.batPct / 100))
                                height: parent.height
                                radius: 3
                                color: host.charging ? "#30D158" : (host.batPct <= 15 ? "#FF453A" : barPal.fg)
                            }
                            Text {
                                visible: screenBar.showBatteryPercent
                                anchors.centerIn: parent
                                text: String(host.batPct)
                                color: barPal.dark ? "#111111" : "#FFFFFF"
                                font.family: host.fontForWeight(Font.Bold, barPal.fam)
                                font.pixelSize: 10
                                font.weight: Font.Bold
                            }
                            BarGlyph {
                                visible: host.charging && !screenBar.showBatteryPercent
                                anchors.centerIn: parent
                                width: 9; height: 9
                                kind: "bolt"
                                color: barPal.dark ? "#111111" : "#FFFFFF"
                            }
                        }
                        Rectangle { x: 26; y: 4.5; width: 2; height: 4; radius: 1; color: barPal.dark ? Qt.rgba(1, 1, 1, 0.45) : Qt.rgba(0, 0, 0, 0.35) }
                    }
                    BarGlyph {
                        visible: host.charging && screenBar.showBatteryPercent
                        anchors.verticalCenter: parent.verticalCenter
                        width: 10; height: 10
                        kind: "bolt"
                        color: "#30D158"
                    }
                }
            }
            BarBtn {
                id: wifiBtn
                shown: (host.wifiPresent || host.showEthernet) && screenBar.widgetEnabled("wifi")
                btnWidth: 32
                active: panel.pop === "wifi"
                label: host.showEthernet && !host.wifiPresent ? I18n.tr("Network") : I18n.tr("Wi-Fi and network")
                onActivated: panel.openPop("wifi", wifiBtn.mapToItem(barBg, 0, 0).x)
                BarGlyph { anchors.centerIn: parent; width: 17; height: 17; kind: host.showEthernet ? "ethernet" : "wifi"; level: host.wifiOn ? (host.wifiLevel || 1) : 3; flag: !host.wifiOn && !host.showEthernet; color: wifiBtn.active ? "#FFFFFF" : ((host.wifiOn || host.showEthernet) ? barPal.fg : barPal.fg2) }
            }
            BarBtn {
                id: searchBtn
                shown: screenBar.showSearch
                btnWidth: 30
                active: panel.pop === "spot"
                label: I18n.tr("Search")
                onActivated: {
                    if (host.launcher !== "") { panel.pop = ""; host.search(); }
                    else panel.openPop("spot", 0);
                }
                BarGlyph { anchors.centerIn: parent; width: 16; height: 16; kind: "search"; color: searchBtn.active ? "#FFFFFF" : barPal.fg }
            }
            BarBtn {
                id: ccBtn
                shown: host.ccEnabled && screenBar.widgetEnabled("controlCenter")
                btnWidth: 34
                active: panel.pop === "cc"
                label: I18n.tr("Control Center")
                onActivated: panel.openPop("cc", 0)
                BarGlyph { anchors.centerIn: parent; width: 17; height: 17; kind: "cc"; color: ccBtn.active ? "#FFFFFF" : barPal.fg }
            }
            // "clock" puts the switcher just before the clock widget (or last, without one).
            // No `visible` binding here: children report effective visibility, so deriving it from
            // them deadlocks at false and hides every right-section plugin. When empty the Row is
            // 0 px wide and relayout() skips it.
            Row {
                id: rightPluginsSlot
                spacing: 4
                height: 30
                PluginSlot { id: pluginBarWidgets; widgets: barBg.rightWidgets.slice(0, barBg.clockAt) }
                WsIndicator { id: wsClockBox; shown: barBg.host.workspacesPosition === "clock" }
                PluginSlot { id: clockBarWidgets; widgets: barBg.rightWidgets.slice(barBg.clockAt) }
            }
            Item {
                id: privacyDotsBox
                readonly property bool dotsOn: host.privacyAny && screenBar.widgetEnabled("privacy")
                visible: dotsOn
                width: dotsOn ? ccDots.width + 4 : 0
                height: 30
                Row {
                    id: ccDots
                    anchors.centerIn: parent
                    spacing: 3
                    Repeater {
                        model: host.privacyDots
                        delegate: Rectangle {
                            required property string modelData
                            width: 7; height: 7; radius: 3.5
                            color: modelData
                            border.width: 0.5
                            border.color: Qt.rgba(0, 0, 0, 0.35)
                        }
                    }
                }
                MouseArea { anchors.fill: parent; onClicked: panel.openPop("cc", 0) }
            }
        }
    }
}
