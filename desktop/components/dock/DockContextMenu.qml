import QtQuick
import UI
import Lerp.Core
import "../.."

DockGlassPanel {
    id: menu
    required property var host
    required property bool open
    required property var menuModel
    required property real menuCx
    required property real menuIconTop
    required property real panelWidth
    required property real fallbackY

    property string armed: ""
    property real menuTailX: -1
    property real menuTextW: 0
    property real menuExtraW: 0
    readonly property real menuW: Math.max(Math.round(168 * host.labelK), Math.min(Math.round(360 * host.labelK), Math.ceil(menuTextW) + Math.round(38 * host.labelK) + menuExtraW))

    // Open cascades, outermost first: { entry, model, x, y, w, token } in this panel's coordinates.
    // An entry with `children` (an array, or function (done) that calls done(array) later) opens one.
    property var levels: []
    property int levelToken: 0
    readonly property real rowH: Math.round(26 * k)
    readonly property real sepH: Math.round(11 * k)
    readonly property real iconSz: Math.round(16 * k)
    readonly property real chevW: Math.round(14 * k)

    signal dismissed

    TextMetrics {
        id: menuTm
        font.pixelSize: Math.max(9, Math.round(13 * menu.host.labelK))
        font.family: menu.host.fontForWeight(Font.Normal, menu.host.fontFamily)
    }

    function textWidth(model) {
        var w = 0;
        for (var i = 0; i < model.length; i++) {
            var e = model[i];
            if (e.kind === "sep")
                continue;
            menuTm.text = I18n.tr(e.label);
            w = Math.max(w, menuTm.advanceWidth);
            if (e.confirm === true) {
                menuTm.text = I18n.tr("Click again to confirm");
                w = Math.max(w, menuTm.advanceWidth);
            }
        }
        return w;
    }

    // Room for row icons and submenu chevrons.
    function extraWidth(model) {
        var icon = false, sub = false;
        for (var i = 0; i < model.length; i++) {
            if (model[i].icon)
                icon = true;
            if (model[i].children)
                sub = true;
        }
        return (icon ? iconSz + Math.round(6 * k) : 0) + (sub ? chevW : 0);
    }

    function measureMenu() {
        var model = menuModel || [];
        menuTextW = textWidth(model);
        menuExtraW = extraWidth(model);
    }

    function widthFor(model) {
        return Math.max(Math.round(168 * k), Math.min(Math.round(360 * k), Math.ceil(textWidth(model)) + Math.round(38 * k) + extraWidth(model)));
    }

    function heightFor(model) {
        var h = 2 * pad;
        for (var i = 0; i < model.length; i++)
            h += model[i].kind === "sep" ? sepH : rowH;
        return h;
    }

    // A cascade beside its parent row: to the right, or to the left when the screen ends; kept on screen.
    function place(l) {
        var w = widthFor(l.model), h = heightFor(l.model), ov = Math.round(4 * k);
        var x = l.parentX + l.parentW - ov;
        if (menu.x + x + w > panelWidth - 8)
            x = l.parentX - w + ov;
        var top = menu.mapToItem(null, 0, 0).y, winH = menu.Window.window ? menu.Window.height : 100000;
        var y = Math.min(l.rowY - pad, winH - 8 - top - h);
        y = Math.max(8 - top, y);
        return {
            entry: l.entry,
            model: l.model,
            token: l.token,
            rowY: l.rowY,
            parentX: l.parentX,
            parentW: l.parentW,
            x: x,
            y: y,
            w: w
        };
    }

    function openSub(depth, row, entry) {
        if (levels.length > depth && levels[depth].entry === entry) {
            closeFrom(depth + 1);
            return;
        }
        var lazy = typeof entry.children === "function";
        var model = lazy ? [
            {
                kind: "item",
                label: I18n.tr("Loading\u2026"),
                disabled: true
            }
        ] : entry.children;
        var token = ++levelToken;
        var parentX = depth === 0 ? 0 : levels[depth - 1].x, parentW = depth === 0 ? width : levels[depth - 1].w;
        var next = levels.slice(0, depth);
        next.push(place({
            entry: entry,
            model: model,
            token: token,
            rowY: row.mapToItem(menu, 0, 0).y,
            parentX: parentX,
            parentW: parentW
        }));
        levels = next;
        if (lazy)
            entry.children(function (list) {
                menu.fillLevel(token, list);
            });
    }

    function fillLevel(token, list) {
        for (var i = 0; i < levels.length; i++) {
            if (levels[i].token !== token)
                continue;
            var next = levels.slice(0, i + 1);
            var l = levels[i];
            next[i] = place({
                entry: l.entry,
                model: list,
                token: token,
                rowY: l.rowY,
                parentX: l.parentX,
                parentW: l.parentW
            });
            levels = next;
            return;
        }
    }

    function closeFrom(depth) {
        if (levels.length > depth)
            levels = levels.slice(0, depth);
    }

    // Hover moves between rows settle after a short delay, so a diagonal move into a submenu
    // does not close it on the way.
    property var hoverRow: null
    Timer {
        id: hoverTimer
        interval: 120
        onTriggered: {
            var h = menu.hoverRow;
            if (!h || !menu.open)
                return;
            if (h.entry.children)
                menu.openSub(h.depth, h.row, h.entry);
            else
                menu.closeFrom(h.depth);
        }
    }
    function rowHovered(depth, row, entry) {
        hoverRow = {
            depth: depth,
            row: row,
            entry: entry
        };
        hoverTimer.interval = levels.length > depth ? 180 : (entry.children ? 60 : 1);
        hoverTimer.restart();
    }

    function activate(entry, depth, row) {
        if (entry.confirm === true && armed !== entry.label) {
            armed = entry.label;
            return;
        }
        var run = entry.run;
        if (!run && entry.children) {
            hoverTimer.stop();
            openSub(depth, row, entry);
            return;
        }
        dismissed();
        if (run)
            run();
    }

    function updateMenuTail() {
        if (!open)
            return;
        var w = menuW;
        var idealX = menuCx - w / 2;
        var clampedX = Math.max(8, Math.min(panelWidth - w - 8, idealX));
        menuTailX = Math.round(menuCx - clampedX);
    }

    onOpenChanged: {
        armed = "";
        levels = [];
        if (!open)
            menuTailX = -1;
        else
            updateMenuTail();
    }
    onMenuModelChanged: {
        armed = "";
        levels = [];
        measureMenu();
        updateMenuTail();
    }

    z: 60
    visible: opacity > 0
    opacity: open ? 1 : 0
    scale: open ? 1 : 0.96
    transformOrigin: Item.Bottom
    Behavior on opacity {
        NumberAnimation {
            duration: Theme.fast
        }
    }
    Behavior on scale {
        NumberAnimation {
            duration: Theme.fast
            easing.type: Easing.OutCubic
        }
    }

    frosted: false
    dark: host.darkMode
    k: host.labelK
    radius: 14 * k
    tailW: 24 * k
    tailH: 9 * k
    tailTipR: 3.6 * k
    readonly property real pad: Math.round(6 * k)

    width: menuW
    bodyH: menuCol.height + 2 * pad
    x: Math.max(8, Math.min(panelWidth - width - 8, menuCx - width / 2))
    y: menuIconTop >= 0 ? menuIconTop - Math.round(10 * k) - height : fallbackY - Math.round(10 * k) - height
    // Lock tailX on open so magnification does not mutate shapeKey and trigger CPU Canvas repaints.
    tailX: menuTailX >= 0 ? menuTailX : width / 2

    // Rows of one level: the panel's own (depth 0) or a cascade's.
    component Rows: Column {
        id: rows
        required property Item owner
        required property var entries
        required property int depth

        Repeater {
            model: rows.entries

            delegate: Item {
                id: mi
                required property var modelData
                readonly property var m: rows.owner
                readonly property bool isSep: modelData.kind === "sep"
                readonly property bool off: !isSep && modelData.disabled === true
                readonly property bool armedNow: !isSep && modelData.confirm === true && m.armed === modelData.label
                readonly property bool hasSub: !isSep && !!modelData.children
                readonly property bool subOpen: hasSub && m.levels.length > rows.depth && m.levels[rows.depth].entry === modelData
                readonly property bool hot: !isSep && !off && mia.containsMouse
                readonly property bool hasIcon: !isSep && !!modelData.icon
                width: rows.width
                height: isSep ? m.sepH : m.rowH

                Rectangle {
                    visible: mi.isSep
                    anchors.verticalCenter: parent.verticalCenter
                    x: Math.round(8 * mi.m.k)
                    width: parent.width - Math.round(16 * mi.m.k)
                    height: 1
                    color: mi.m.dark ? Qt.rgba(1, 1, 1, 0.13) : Qt.rgba(0, 0, 0, 0.12)
                }
                Rectangle {
                    visible: mi.hot || (mi.subOpen && !mi.off)
                    anchors.fill: parent
                    radius: Math.round(6 * mi.m.k)
                    color: mi.armedNow ? "#FF453A" : (mi.hot ? mi.m.host.accent : (mi.m.dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.10)))
                }
                Image {
                    id: rowIcon
                    visible: mi.hasIcon
                    x: Math.round(9 * mi.m.k)
                    anchors.verticalCenter: parent.verticalCenter
                    width: mi.m.iconSz
                    height: mi.m.iconSz
                    sourceSize: Qt.size(mi.m.iconSz * 2, mi.m.iconSz * 2)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    source: mi.hasIcon ? mi.modelData.icon : ""
                }
                Text {
                    visible: !mi.isSep
                    x: Math.round(11 * mi.m.k) + (mi.hasIcon ? mi.m.iconSz + Math.round(4 * mi.m.k) : 0)
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - x - Math.round(11 * mi.m.k) - (mi.hasSub ? mi.m.chevW : 0)
                    elide: mi.hasIcon ? Text.ElideMiddle : Text.ElideRight
                    text: mi.isSep ? "" : (mi.armedNow ? I18n.tr("Click again to confirm") : I18n.tr(mi.modelData.label))
                    color: mi.hot ? "white" : (mi.off ? (mi.m.dark ? Qt.rgba(1, 1, 1, 0.30) : Qt.rgba(0, 0, 0, 0.28)) : (mi.m.dark ? Qt.rgba(1, 1, 1, 0.92) : Qt.rgba(0, 0, 0, 0.86)))
                    font.pixelSize: Math.max(9, Math.round(13 * mi.m.k))
                    font.family: mi.m.host.fontForWeight(Font.Normal, mi.m.host.fontFamily)
                }
                Text {
                    visible: mi.hasSub
                    anchors.right: parent.right
                    anchors.rightMargin: Math.round(9 * mi.m.k)
                    anchors.verticalCenter: parent.verticalCenter
                    text: "\u203A"
                    color: mi.hot ? "white" : (mi.m.dark ? Qt.rgba(1, 1, 1, 0.7) : Qt.rgba(0, 0, 0, 0.6))
                    font.pixelSize: Math.max(10, Math.round(15 * mi.m.k))
                    font.family: mi.m.host.fontForWeight(Font.Normal, mi.m.host.fontFamily)
                }
                MouseArea {
                    id: mia
                    anchors.fill: parent
                    enabled: !mi.isSep && !mi.off
                    hoverEnabled: true
                    onContainsMouseChanged: {
                        if (!containsMouse && mi.m.armed === mi.modelData.label)
                            mi.m.armed = "";
                        if (containsMouse)
                            mi.m.rowHovered(rows.depth, mi, mi.modelData);
                    }
                    onClicked: mi.m.activate(mi.modelData, rows.depth, mi)
                }
            }
        }
    }

    Rows {
        id: menuCol
        x: menu.pad
        y: menu.pad
        width: menu.width - 2 * menu.pad
        owner: menu
        entries: menu.menuModel
        depth: 0
    }

    Repeater {
        model: menu.levels

        delegate: DockGlassPanel {
            id: cascade
            required property var modelData
            required property int index
            z: 1 + index
            x: modelData.x
            y: modelData.y
            width: modelData.w
            bodyH: subRows.height + 2 * menu.pad
            frosted: false
            dark: menu.dark
            k: menu.k
            radius: menu.radius
            shadowDark: menu.shadowDark
            shadowLight: menu.shadowLight

            Rows {
                id: subRows
                x: menu.pad
                y: menu.pad
                width: cascade.width - 2 * menu.pad
                owner: menu
                entries: cascade.modelData.model
                depth: cascade.index + 1
            }
        }
    }
}
