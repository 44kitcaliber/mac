import QtQuick
import UI
import LerpCore
import LerpFiles
import "dock"
import "DockStackFan.js" as Fan

// The open folder stack as a Fan, ported from WacOS pilhas.rs (see DockStackFan.js).
// It fills a full-screen surface of its own, so the arc is never clipped by the Dock's surface.
Item {
    id: stack

    required property var host
    property var files: []
    property string folder: ""
    property real anchorX: 0
    property real anchorY: 0
    property real workTop: 0
    property bool shown: false
    // True while a file is dragged out: the surface keeps no input so the drop lands on what is under it.
    property bool dragging: false
    readonly property bool menuOpen: menuEntry !== null
    // Drives the surface's visibility. Never bind the surface to this item's visible: a hidden
    // window hides its content, so the item would stay invisible and the stack could not reopen.
    readonly property bool active: shown || closing || dragging

    signal close()

    readonly property var shownFiles: (files || []).slice(0, Fan.capacity(anchorY, workTop))
    readonly property int n: shownFiles.length
    readonly property real curveK: Fan.curve(n, width - anchorX)
    readonly property string buttonLabel: I18n.tr("Open in Files")
    readonly property bool dark: host.darkMode
    property var widths: []

    property real ms: 0
    property bool closing: false
    readonly property bool settled: Fan.settled(ms, n, closing)
    property int hover: -1
    property int pressIdx: -1
    property real pressX: 0
    property real pressY: 0

    property var menuEntry: null
    property var menuModel: []
    property real menuCx: 0
    property real menuTop: 0

    visible: active

    onShownChanged: {
        hover = -1;
        pressIdx = -1;
        menuEntry = null;
        if (shown) {
            closing = false;
            ms = Theme.reduceMotion ? 100000 : 0;
            keys.forceActiveFocus();
        } else if (!Theme.reduceMotion) {
            closing = true;
            ms = 0;
        } else {
            closing = false;
        }
    }
    onShownFilesChanged: measure()
    onButtonLabelChanged: measure()
    Component.onCompleted: measure()

    FrameAnimation {
        running: stack.active && !stack.settled
        onTriggered: {
            stack.ms += frameTime * 1000;
            // Ended here, not from a settled handler: settled depends on closing (binding loop).
            if (stack.closing && Fan.settled(stack.ms, stack.n, true)) stack.closing = false;
        }
    }

    // Re-read the folder while open: finished downloads join and deleted files leave without re-animating.
    Timer {
        interval: 1000
        repeat: true
        running: stack.shown && !stack.dragging
        onTriggered: stack.host.loadStack(stack.folder, true)
    }

    TextMetrics {
        id: tm
        font.family: stack.host.fontForWeight(Font.Normal, stack.host.fontFamily)
        font.pixelSize: Fan.LABEL_FONT
    }
    // Reads shownFiles directly: in its change handler the derived n may still hold the old count.
    function measure() {
        var w = [], list = shownFiles, count = list.length;
        for (var i = 0; i <= count; i++) {
            tm.text = i < count ? String(list[i].name || "") : buttonLabel;
            w.push(Fan.labelWidth(tm.advanceWidth));
        }
        widths = w;
    }

    function hitAt(x, y) {
        return Fan.hit(x, y, anchorX, anchorY, curveK, widths);
    }

    function iconUrl(e) {
        var icon = String(e.icon || "");
        return icon.charAt(0) === "/" ? "file://" + icon : host.iconSrc(icon, Fan.ICON);
    }

    function startDrag(i) {
        var e = shownFiles[i];
        pressIdx = -1;
        if (!e) return;
        dragging = true;
        // A fan collapses once one of its files is dragged out.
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

    function openMenu(i) {
        var e = shownFiles[i];
        var c = Fan.center(i, anchorX, anchorY, curveK);
        // Choosing an action closes the stack too, unless the entry keeps it open to show the result.
        menuModel = host.stackEntryMenu(e).map(function (m) {
            if (!m.run) return m;
            var run = m.run, keep = m.keepOpen === true;
            return { kind: m.kind, label: m.label, run: function () { run(); if (!keep) stack.close(); } };
        });
        menuCx = c.x;
        menuTop = c.y - Fan.ICON / 2;
        menuEntry = e;
    }

    Item {
        id: keys
        focus: true
        Keys.onEscapePressed: {
            if (stack.menuOpen) stack.menuEntry = null;
            else stack.close();
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: stack.shown && !stack.dragging
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPositionChanged: mouse => {
            if (stack.menuOpen) return;
            stack.hover = stack.hitAt(mouse.x, mouse.y);
            if (stack.pressIdx >= 0 && stack.pressIdx < stack.n && (mouse.buttons & Qt.LeftButton)
                && Math.abs(mouse.x - stack.pressX) + Math.abs(mouse.y - stack.pressY) >= 6)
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
            stack.pressIdx = stack.hitAt(mouse.x, mouse.y);
            stack.pressX = mouse.x;
            stack.pressY = mouse.y;
        }
        onReleased: mouse => {
            var i = stack.pressIdx;
            stack.pressIdx = -1;
            if (i === -2 || stack.dragging) return;
            if (mouse.button === Qt.RightButton && i >= 0 && i < stack.n) stack.openMenu(i);
            else if (mouse.button === Qt.RightButton && i === stack.n) return;
            else if (stack.hitAt(mouse.x, mouse.y) === i) stack.activate(i);
        }
    }

    Repeater {
        model: stack.n + 1

        delegate: Item {
            id: slot
            required property int index
            readonly property bool isButton: index === stack.n
            readonly property var entry: isButton ? null : stack.shownFiles[index]
            readonly property var to: Fan.center(index, stack.anchorX, stack.anchorY, stack.curveK)
            readonly property real p: !stack.closing && stack.settled ? 1 : Fan.progress(index, stack.ms, stack.closing)
            readonly property real fromY: stack.anchorY + Fan.FROM_DY
            readonly property bool hot: stack.hover === index || (stack.menuOpen && stack.menuEntry === entry)
            readonly property real labelW: stack.widths[index] || 0

            // Bottom slots draw over the ones above them.
            z: stack.n - index
            x: stack.anchorX + (to.x - stack.anchorX) * p
            y: fromY + (to.y - fromY) * p
            scale: Fan.FROM_SCALE + (1 - Fan.FROM_SCALE) * Math.min(1, p)
            transformOrigin: Item.TopLeft
            opacity: Math.max(0, Math.min(1, p * 1.4))
            visible: p > 0.001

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
                source: slot.entry ? stack.iconUrl(slot.entry) : ""
            }

            Rectangle {
                visible: slot.isButton
                x: -Fan.BUTTON_R
                y: -Fan.BUTTON_R
                width: Fan.BUTTON_R * 2
                height: width
                radius: Fan.BUTTON_R
                color: stack.dark ? Qt.rgba(0.30, 0.30, 0.32, 0.95) : Qt.rgba(0.96, 0.96, 0.97, 0.98)

                Canvas {
                    anchors.fill: parent
                    readonly property color ink: stack.dark ? Qt.rgba(1, 1, 1, 0.9) : Qt.rgba(0, 0, 0, 0.75)
                    onInkChanged: requestPaint()
                    onPaint: {
                        var g = getContext("2d"), c = width / 2;
                        g.reset();
                        g.strokeStyle = ink;
                        g.lineWidth = 2;
                        g.beginPath();
                        g.moveTo(c - 5, c + 5);
                        g.lineTo(c + 5, c - 5);
                        g.moveTo(c - 2, c - 5);
                        g.lineTo(c + 5, c - 5);
                        g.lineTo(c + 5, c + 2);
                        g.stroke();
                    }
                }
            }

            Rectangle {
                x: -Fan.ICON / 2 - Fan.LABEL_GAP - slot.labelW
                y: -Fan.LABEL_H / 2
                width: slot.labelW
                height: Fan.LABEL_H
                radius: Fan.LABEL_H / 2
                color: slot.hot ? Qt.rgba(0.04, 0.48, 1, 0.95) : Qt.rgba(0.12, 0.12, 0.13, 0.82)

                Text {
                    x: Fan.LABEL_PAD_L
                    width: parent.width - Fan.LABEL_PAD_L - Fan.LABEL_PAD_R
                    anchors.verticalCenter: parent.verticalCenter
                    text: slot.isButton ? stack.buttonLabel : (slot.entry ? String(slot.entry.name || "") : "")
                    color: Qt.rgba(1, 1, 1, 0.95)
                    font: tm.font
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }
            }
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
