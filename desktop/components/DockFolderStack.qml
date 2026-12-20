import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import UI
import Lerp.Core
import Lerp.Files
import "dock"
import "DockStackFan.js" as Fan

// The open folder stack, after macOS Tahoe's Dock: a Fan bending up a 3000 px circle from the tile,
// or a Grid cartouche (see DockStackFan.js). It fills a full-screen surface of its own, so neither is
// ever clipped by the Dock's surface. The List view is a Dock menu (DockWindow), not this item.
Item {
    id: stack

    required property var host
    property var files: []
    // Entries in the folder; files may hold fewer (DockStackSort.LIMIT). "N More in Files" counts these.
    property int total: files ? files.length : 0
    property string folder: ""
    // "auto" | "fan" | "grid": the folder's View content as.
    property string viewAs: "auto"
    property bool sideDock: false
    property real anchorX: 0
    // The tile's top edge and the Dock's top edge (resting, unmagnified), and the menu bar's height.
    property real tileTop: 0
    property real dockTop: height
    property real workTop: 0
    property bool shown: false
    // False while the folder listing is loading: the stack opens, and picks its view, once it arrives.
    property bool ready: true
    // Shift held on the click: the open runs at Tahoe's slow-motion 5 s.
    property bool slow: false
    // True while a file is dragged out: the surface keeps no input so the drop lands on what is under it.
    property bool dragging: false
    readonly property bool menuOpen: menuEntry !== null
    // Drives the surface's visibility. Never bind the surface to this item's visible: a hidden
    // window hides its content, so the item would stay invisible and the stack could not reopen.
    readonly property bool active: shown || closing || dragging

    signal close

    readonly property int count: Math.max(total, (files || []).length)
    readonly property var stageSize: Fan.stage(width, height, workTop, Math.max(0, height - dockTop), sideDock)
    readonly property int slotCount: Fan.slots(stageSize.h)
    // Locked when the stack opens, so a refresh of the listing never swaps Fan and Grid under the pointer.
    property string view: "fan"
    readonly property var split: Fan.fanSplit(count, slotCount)
    readonly property var shownFiles: view === "fan" ? (files || []).slice(0, split.files) : (files || [])
    readonly property int n: shownFiles.length
    readonly property int more: view === "fan" ? count - n : 0
    readonly property string buttonLabel: more <= 0 ? I18n.tr("Open in Files") : more === 1 ? I18n.tr("1 More in Files") : I18n.tr("%1 More in Files").arg(Number(more).toLocaleString(Qt.locale(), "f", 0))
    readonly property bool dark: host.darkMode
    readonly property bool rtl: Qt.application.layoutDirection === Qt.RightToLeft
    readonly property real fanY: Fan.anchorY(tileTop)
    readonly property real fanK: Fan.flatten(n + 1, width - anchorX)
    readonly property var gridSize: Fan.grid(count, stageSize.w, stageSize.h)
    property var widths: []

    property real ms: 0
    property bool closing: false
    property bool waiting: false
    readonly property real duration: slow ? Fan.SLOW_MS : Fan.OPEN_MS
    readonly property bool settled: Fan.settled(ms, closing, duration)
    readonly property real p: settled && !closing ? 1 : Fan.progress(ms, closing, duration)
    readonly property real fade: settled && !closing ? 1 : Fan.opacity(ms, closing, duration)
    property int hover: -1
    property int pressIdx: -1
    property real pressX: 0
    property real pressY: 0

    property var menuEntry: null
    property var menuModel: []
    property real menuCx: 0
    property real menuTop: 0

    visible: active

    function begin() {
        waiting = false;
        var v = Fan.viewFor(viewAs, count, slotCount, sideDock);
        view = v === "grid" ? "grid" : "fan";
        measure();
        ms = Theme.reduceMotion ? 100000 : 0;
    }

    onShownChanged: {
        hover = -1;
        pressIdx = -1;
        menuEntry = null;
        if (shown) {
            closing = false;
            if (ready)
                begin();
            else {
                waiting = true;
                ms = 0;
            }
            keys.forceActiveFocus();
        } else if (waiting) {
            waiting = false;
            closing = false;
        } else if (!Theme.reduceMotion) {
            // A close mid-open runs back from where the open got to.
            var from = settled ? 0 : Math.max(0, duration - ms);
            closing = true;
            ms = from;
        } else {
            closing = false;
        }
    }
    onReadyChanged: if (ready && shown && waiting)
        begin()
    onShownFilesChanged: measure()
    onButtonLabelChanged: measure()
    Component.onCompleted: measure()

    FrameAnimation {
        running: stack.active && !stack.waiting && !stack.settled
        onTriggered: {
            stack.ms += frameTime * 1000;
            // Ended here, not from a settled handler: settled depends on closing (binding loop).
            if (stack.closing && Fan.settled(stack.ms, true, stack.duration))
                stack.closing = false;
        }
    }

    // Re-read the folder while open: finished downloads join and deleted files leave without re-animating.
    Timer {
        interval: 1000
        repeat: true
        running: stack.shown && !stack.dragging && !stack.waiting
        onTriggered: stack.host.loadStack(stack.folder, true)
    }

    TextMetrics {
        id: tm
        font.family: stack.host.fontForWeight(Font.Normal, stack.host.fontFamily)
        font.pixelSize: Fan.LABEL_FONT
    }
    // Reads shownFiles directly: in its change handler the derived n may still hold the old count.
    function measure() {
        if (view !== "fan") {
            widths = [];
            return;
        }
        var w = [], list = shownFiles, c = list.length;
        for (var i = 0; i <= c; i++) {
            tm.text = i < c ? String(list[i].name || "") : buttonLabel;
            w.push(Fan.labelWidth(tm.advanceWidth));
        }
        widths = w;
    }

    function hitAt(x, y) {
        return Fan.hit(x, y, anchorX, fanY, fanK, widths, rtl);
    }

    function iconUrl(e, px) {
        var icon = String(e.icon || "");
        return icon.charAt(0) === "/" ? "file://" + icon : host.iconSrc(icon, px);
    }

    function themeIcon(name, px) {
        return host.themeIconSrc ? host.themeIconSrc(name, px) : "";
    }

    function startDrag(i) {
        var e = shownFiles[i];
        pressIdx = -1;
        if (!e)
            return;
        dragging = true;
        // A stack collapses once one of its files is dragged out.
        close();
        FileDrag.start([e.path], String(e.icon || ""), "", Fan.ICON);
        dragging = false;
    }

    function activate(i) {
        if (i === n) {
            close();
            Surfaces.openFiles(folder);
        } else if (i >= 0) {
            var e = shownFiles[i];
            close();
            host.openStackEntry(e);
        } else {
            close();
        }
    }

    // cx/top: where the menu hangs, in this item's coordinates.
    function openMenu(i, cx, top) {
        var e = shownFiles[i];
        // Choosing an action closes the stack too, unless the entry keeps it open to show the result.
        menuModel = host.stackEntryMenu(e).map(function (m) {
            if (!m.run)
                return m;
            var run = m.run, keep = m.keepOpen === true;
            return {
                kind: m.kind,
                label: m.label,
                run: function () {
                    run();
                    if (!keep)
                        stack.close();
                }
            };
        });
        menuCx = cx;
        menuTop = top;
        menuEntry = e;
    }

    function openFanMenu(i) {
        var c = Fan.center(i, anchorX, fanY, fanK);
        openMenu(i, c.x, c.y - Fan.ICON / 2);
    }

    // The button's arrow glyph: the theme's dock-open-in-finder* template tinted like a vibrant label,
    // else an original vector arrow (ring: the Grid's variant inside a circle outline).
    component OpenGlyph: Item {
        id: og

        required property url source
        required property color ink
        property bool ring: false

        Image {
            id: tmpl
            anchors.fill: parent
            visible: false
            source: og.source
            sourceSize: Qt.size(og.width * 2, og.height * 2)
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
        }
        // The template is black with alpha: brightness lifts it to white, colorization then inks it.
        MultiEffect {
            anchors.fill: parent
            visible: tmpl.status === Image.Ready
            source: tmpl
            brightness: 1
            colorization: 1
            colorizationColor: og.ink
        }
        Shape {
            visible: tmpl.status !== Image.Ready
            width: 64
            height: 64
            scale: og.width / 64
            transformOrigin: Item.TopLeft
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: og.ring ? og.ink : "transparent"
                strokeWidth: og.ring ? 1.5 : 0
                fillColor: "transparent"
                PathAngleArc {
                    centerX: 32
                    centerY: 32
                    radiusX: og.ring ? 20.5 : 0
                    radiusY: og.ring ? 20.5 : 0
                    startAngle: 0
                    sweepAngle: 360
                }
            }
            ShapePath {
                strokeColor: "transparent"
                fillColor: og.ink
                PathSvg {
                    path: og.ring ? "M 43 31 L 34 23.4 L 34 27.6 C 26.5 27.6 22 32.8 22 39.3 C 22 40.7 23.6 41 24.3 39.8 C 26.4 35.8 29.5 34.5 34 34.5 L 34 38.6 Z" : "M 48 29.5 L 35 18.5 L 35 24.5 C 24 24.5 17.5 32 17.5 41.5 C 17.5 43.5 19.8 44 20.8 42.3 C 24 36.5 28.5 34.5 35 34.5 L 35 40.5 Z"
                }
            }
        }
    }

    readonly property color glyphInk: dark ? Qt.rgba(1, 1, 1, 0.92) : Qt.rgba(0.16, 0.16, 0.16, 0.92)

    Item {
        id: keys
        focus: true
        Keys.onEscapePressed: {
            if (stack.menuOpen)
                stack.menuEntry = null;
            else
                stack.close();
        }
    }

    // Fan input: one area hit-tests the rotated rows; a click anywhere else closes the stack.
    // In the Grid it only takes clicks outside the panel.
    MouseArea {
        anchors.fill: parent
        enabled: stack.shown && !stack.dragging && !stack.waiting
        hoverEnabled: stack.view === "fan"
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPositionChanged: mouse => {
            if (stack.menuOpen || stack.view !== "fan")
                return;
            stack.hover = stack.hitAt(mouse.x, mouse.y);
            if (stack.pressIdx >= 0 && stack.pressIdx < stack.n && (mouse.buttons & Qt.LeftButton) && Math.abs(mouse.x - stack.pressX) + Math.abs(mouse.y - stack.pressY) >= 6)
                stack.startDrag(stack.pressIdx);
        }
        // The stack stays open when the pointer leaves it, as on macOS; only the highlight goes.
        onExited: stack.hover = -1
        onPressed: mouse => {
            if (stack.menuOpen) {
                stack.menuEntry = null;
                stack.pressIdx = -2;
                return;
            }
            stack.pressIdx = stack.view === "fan" ? stack.hitAt(mouse.x, mouse.y) : -1;
            stack.pressX = mouse.x;
            stack.pressY = mouse.y;
        }
        onReleased: mouse => {
            var i = stack.pressIdx;
            stack.pressIdx = -1;
            if (i === -2 || stack.dragging)
                return;
            if (mouse.button === Qt.RightButton && i >= 0 && i < stack.n)
                stack.openFanMenu(i);
            else if (mouse.button === Qt.RightButton && i === stack.n)
                return;
            else if (i < 0 || stack.hitAt(mouse.x, mouse.y) === i)
                stack.activate(i);
        }
    }

    Repeater {
        model: stack.view === "fan" ? stack.n + 1 : 0

        delegate: Item {
            id: slot

            required property int index
            readonly property bool isButton: index === stack.n
            readonly property var entry: isButton ? null : stack.shownFiles[index]
            readonly property var at: Fan.along(index, stack.p, stack.anchorX, stack.fanY, stack.fanK)
            readonly property bool hot: stack.hover === index || (stack.menuOpen && stack.menuEntry === entry)
            readonly property real labelW: stack.widths[index] || 0

            // Bottom slots draw over the ones above them.
            z: stack.n - index
            x: at.x
            y: at.y
            opacity: stack.fade
            visible: stack.p > 0.0005 && opacity > 0.001

            // Zero-size, so the tilt and the scale pivot on the icon's centre; the pill turns with the icon.
            Item {
                rotation: slot.at.rot
                scale: Fan.scaleAt(stack.p)

                // Soft shadow under the icon (Tahoe's stackitemshadow: 1.5x the item, 15 px lower, 0.4).
                Shape {
                    visible: !slot.isButton
                    x: -width / 2
                    y: -height / 2 + Fan.SHADOW_DY
                    width: Fan.ITEM * Fan.SHADOW_K
                    height: width
                    opacity: Fan.SHADOW_OPACITY

                    ShapePath {
                        strokeColor: "transparent"
                        fillGradient: RadialGradient {
                            centerX: 48
                            centerY: 48
                            centerRadius: 48
                            focalX: 48
                            focalY: 48
                            GradientStop {
                                position: 0
                                color: Qt.rgba(0, 0, 0, 0.85)
                            }
                            GradientStop {
                                position: 0.45
                                color: Qt.rgba(0, 0, 0, 0.45)
                            }
                            GradientStop {
                                position: 1
                                color: Qt.rgba(0, 0, 0, 0)
                            }
                        }
                        PathRectangle {
                            width: 96
                            height: 96
                        }
                    }
                }

                Image {
                    visible: !slot.isButton
                    x: -Fan.ICON / 2
                    y: -Fan.ICON / 2
                    width: Fan.ICON
                    height: Fan.ICON
                    sourceSize: Qt.size(Fan.ICON * 2, Fan.ICON * 2)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: true
                    source: slot.entry ? stack.iconUrl(slot.entry, Fan.ICON) : ""
                }

                // The button: a 56 px material disc under the 64 px glyph, no shadow.
                Rectangle {
                    visible: slot.isButton
                    x: -Fan.DISC / 2
                    y: -Fan.DISC / 2
                    width: Fan.DISC
                    height: Fan.DISC
                    radius: Fan.DISC / 2
                    color: stack.dark ? Qt.rgba(0.23, 0.23, 0.24, 0.92) : Qt.rgba(0.965, 0.965, 0.965, 0.95)
                    border.width: 1
                    border.color: stack.dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.08)
                }
                OpenGlyph {
                    visible: slot.isButton
                    x: -Fan.ICON / 2
                    y: -Fan.ICON / 2
                    width: Fan.ICON
                    height: Fan.ICON
                    source: slot.isButton ? stack.themeIcon("dock-open-in-finder-64", Fan.ICON) : ""
                    ink: stack.glyphInk
                }

                Rectangle {
                    x: stack.rtl ? Fan.ICON / 2 + Fan.LABEL_GAP : -Fan.ICON / 2 - Fan.LABEL_GAP - slot.labelW
                    y: -Fan.LABEL_H / 2
                    width: slot.labelW
                    height: Fan.LABEL_H
                    radius: Fan.LABEL_R
                    color: slot.hot ? stack.host.accent : (stack.dark ? Qt.rgba(0.12, 0.12, 0.13, 0.80) : Qt.rgba(0.97, 0.97, 0.98, 0.88))
                    border.width: slot.hot ? 0 : 1
                    border.color: stack.dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.06)

                    Text {
                        x: Fan.LABEL_PAD
                        width: parent.width - 2 * Fan.LABEL_PAD
                        anchors.verticalCenter: parent.verticalCenter
                        horizontalAlignment: Text.AlignHCenter
                        text: slot.isButton ? stack.buttonLabel : (slot.entry ? String(slot.entry.name || "") : "")
                        color: slot.hot || stack.dark ? Qt.rgba(1, 1, 1, 0.95) : Qt.rgba(0, 0, 0, 0.86)
                        font: tm.font
                        elide: Text.ElideMiddle
                        maximumLineCount: 1
                    }
                }
            }
        }
    }

    // Grid: Tahoe's DOCKStackGridLayer in a cartouche whose tail points at the tile.
    Item {
        id: gridView

        readonly property var g: stack.gridSize
        readonly property real panelX: Fan.gridX(stack.anchorX, g.width, stack.width)
        readonly property real bottomY: stack.dockTop - Fan.GRID_LIFT

        visible: stack.view === "grid" && stack.p > 0.0005
        x: panelX
        y: bottomY - height
        width: g.width
        height: g.height + chrome.tailH
        opacity: stack.fade
        scale: 0.85 + 0.15 * stack.p
        transformOrigin: Item.Bottom

        DockStackCartouche {
            id: chrome
            anchors.fill: parent
            dark: stack.dark
            bodyH: gridView.g.height
            tailX: Math.max(Fan.GRID_RADIUS + 12, Math.min(gridView.width - Fan.GRID_RADIUS - 12, stack.anchorX - gridView.panelX))
        }

        // Swallows clicks on the panel's padding so they do not close the stack.
        MouseArea {
            width: parent.width
            height: gridView.g.height
            acceptedButtons: Qt.LeftButton | Qt.RightButton
        }

        Text {
            x: 17
            y: 8
            width: parent.width - 34
            height: 22
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            text: stack.folder.replace(/\/+$/, "").split("/").pop()
            color: stack.dark ? Qt.rgba(1, 1, 1, 0.92) : Qt.rgba(0, 0, 0, 0.86)
            font.family: stack.host.fontForWeight(Font.DemiBold, stack.host.fontFamily)
            font.pixelSize: 14
            font.weight: Font.DemiBold
            elide: Text.ElideMiddle
        }

        GridView {
            id: cells
            x: Fan.GRID_PAD_W / 2
            y: Fan.GRID_TITLE_H
            width: gridView.g.cols * gridView.g.cell
            height: gridView.g.rows * gridView.g.cell
            cellWidth: gridView.g.cell
            cellHeight: gridView.g.cell
            clip: gridView.g.scroll
            interactive: gridView.g.scroll
            boundsBehavior: Flickable.StopAtBounds
            model: stack.view === "grid" ? stack.n + 1 : 0

            delegate: Item {
                id: cell

                required property int index
                readonly property bool isButton: index === stack.n
                readonly property var entry: isButton ? null : stack.shownFiles[index]
                readonly property bool hot: ca.containsMouse || (stack.menuOpen && stack.menuEntry === entry)
                readonly property real img: gridView.g.image
                z: hot ? 2 : 0
                width: gridView.g.cell
                height: gridView.g.cell

                Rectangle {
                    x: 6
                    y: 2
                    width: parent.width - 12
                    height: parent.height - 26
                    radius: 12
                    visible: cell.hot
                    color: stack.dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.07)
                }
                Image {
                    visible: !cell.isButton
                    x: 14
                    y: 6
                    width: cell.img
                    height: cell.img
                    sourceSize: Qt.size(cell.img * 2, cell.img * 2)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: true
                    source: cell.entry ? stack.iconUrl(cell.entry, cell.img) : ""
                }
                OpenGlyph {
                    visible: cell.isButton
                    x: 14
                    y: 6
                    width: cell.img
                    height: cell.img
                    ring: true
                    source: cell.isButton ? stack.themeIcon("dock-open-in-finder", cell.img) : ""
                    ink: stack.dark ? Qt.rgba(1, 1, 1, 0.85) : Qt.rgba(0.16, 0.16, 0.16, 0.85)
                }

                // Name strip: one middle-elided line; on hover the full name in a pill over the neighbours.
                Text {
                    id: nameText
                    visible: !cell.hot
                    x: 1
                    y: cell.height - Fan.GRID_LABEL_H
                    width: cell.width - 2
                    height: 22
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: cell.isButton ? I18n.tr("Open in Files") : (cell.entry ? String(cell.entry.name || "") : "")
                    color: stack.dark ? Qt.rgba(1, 1, 1, 0.92) : Qt.rgba(0, 0, 0, 0.86)
                    font: tm.font
                    elide: Text.ElideMiddle
                    maximumLineCount: 1
                }
                Rectangle {
                    visible: cell.hot
                    readonly property real want: Math.min(Fan.LABEL_TEXT_MAX, fullName.implicitWidth) + 16
                    width: Math.min(want, Math.max(cell.width - 2, cells.width - 4))
                    height: 22
                    radius: 11
                    x: Math.max(-cell.x + 2 + cells.contentX, Math.min(cells.contentX + cells.width - cell.x - width - 2, (cell.width - width) / 2))
                    y: nameText.y
                    color: stack.host.accent

                    Text {
                        id: fullName
                        x: 8
                        width: parent.width - 16
                        anchors.verticalCenter: parent.verticalCenter
                        horizontalAlignment: Text.AlignHCenter
                        text: nameText.text
                        color: "white"
                        font: tm.font
                        elide: Text.ElideMiddle
                        maximumLineCount: 1
                    }
                }

                MouseArea {
                    id: ca
                    anchors.fill: parent
                    enabled: stack.shown && !stack.dragging
                    hoverEnabled: true
                    preventStealing: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    property bool armed: false
                    onPressed: mouse => {
                        if (stack.menuOpen) {
                            stack.menuEntry = null;
                            armed = false;
                            return;
                        }
                        armed = true;
                        stack.pressX = mouse.x;
                        stack.pressY = mouse.y;
                    }
                    onPositionChanged: mouse => {
                        if (armed && !cell.isButton && (mouse.buttons & Qt.LeftButton) && Math.abs(mouse.x - stack.pressX) + Math.abs(mouse.y - stack.pressY) >= 6) {
                            armed = false;
                            stack.startDrag(cell.index);
                        }
                    }
                    onReleased: mouse => {
                        if (!armed || !containsMouse)
                            return;
                        armed = false;
                        if (mouse.button === Qt.RightButton) {
                            if (cell.isButton)
                                return;
                            var top = cell.mapToItem(stack, cell.width / 2, 6);
                            stack.openMenu(cell.index, top.x, top.y);
                        } else {
                            stack.activate(cell.index);
                        }
                    }
                }
            }
        }

        // Scroll indicator, when the folder holds more than the stage fits.
        Rectangle {
            visible: gridView.g.scroll
            x: cells.x + cells.width + 2
            y: cells.y + cells.visibleArea.yPosition * cells.height
            width: 4
            height: Math.max(16, cells.visibleArea.heightRatio * cells.height)
            radius: 2
            color: stack.dark ? Qt.rgba(1, 1, 1, 0.35) : Qt.rgba(0, 0, 0, 0.30)
        }
    }

    DockContextMenu {
        host: stack.host
        open: stack.menuOpen
        menuModel: stack.menuModel
        menuCx: stack.menuCx
        menuIconTop: stack.menuTop
        panelWidth: stack.width
        fallbackY: stack.menuTop
        shadowDark: 0.20
        shadowLight: 0.18
        z: 100
        onDismissed: stack.menuEntry = null
    }
}
