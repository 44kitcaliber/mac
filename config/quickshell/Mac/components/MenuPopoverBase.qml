import QtQuick
import QtQuick.Effects
import UI
import LerpCore

Item {
    id: base

    required property var host
    required property var panel
    required property bool shown
    required property real anchorX
    property real glassTint: host.glassOpacity
    property int rowCount: 0
    property var rowValidFn: function (i) { return false; }

    property int sel: -1
    property bool kbNav: false
    property bool altHeld: false
    property bool shiftHeld: false

    signal activated(int index)
    signal leftPressed()
    signal rightPressed()
    signal backspacePressed()
    // Opt-in (app menus): plain or Alt+letter presses for mnemonic access.
    property bool acceptsLetters: false
    signal letterPressed(string ch, bool alt)

    default property alias content: body.data

    z: 10
    width: 232
    x: Math.round(Math.max(6, Math.min(panel.width - width * host.barPopupScale - 6, anchorX)))
    y: host.barH + 1
    opacity: shown ? 1 : 0
    visible: opacity > 0
    scale: host.barPopupScale * (shown ? 1 : 0.97)
    transformOrigin: Item.TopLeft
    focus: shown

    onShownChanged: {
        if (!shown) { altHeld = false; shiftHeld = false; }
    }
    onVisibleChanged: if (visible) forceActiveFocus()
    Component.onCompleted: if (visible) forceActiveFocus()

    Behavior on opacity { NumberAnimation { duration: Theme.fast } }
    Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }

    function valid(i) {
        return i >= 0 && i < rowCount && rowValidFn(i);
    }

    function firstValid() {
        for (var i = 0; i < rowCount; i++) if (valid(i)) return i;
        return -1;
    }

    function lastValid() {
        for (var i = rowCount - 1; i >= 0; i--) if (valid(i)) return i;
        return -1;
    }

    function move(d) {
        if (rowCount === 0) return;
        var i = valid(sel) ? sel : (d > 0 ? -1 : rowCount);
        for (var n = 0; n < rowCount; n++) {
            i = (i + d + rowCount) % rowCount;
            if (valid(i)) { sel = i; return; }
        }
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Alt || (event.modifiers & Qt.AltModifier)) base.altHeld = true;
        if (event.key === Qt.Key_Shift || (event.modifiers & Qt.ShiftModifier)) base.shiftHeld = true;
        if (event.key === Qt.Key_Alt || event.key === Qt.Key_Shift) return;
        base.kbNav = true;
        if (event.key === Qt.Key_Down) base.move(1);
        else if (event.key === Qt.Key_Up) base.move(-1);
        else if (event.key === Qt.Key_Home) base.sel = base.firstValid();
        else if (event.key === Qt.Key_End) {
            var last = base.lastValid();
            if (last >= 0) base.sel = last;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) base.activated(base.sel);
        else if (event.key === Qt.Key_Escape) base.panel.pop = "";
        else if (event.key === Qt.Key_Right) base.rightPressed();
        else if (event.key === Qt.Key_Left) base.leftPressed();
        else if (event.key === Qt.Key_Backspace) base.backspacePressed();
        else if (base.acceptsLetters && ((event.key >= Qt.Key_A && event.key <= Qt.Key_Z) || (event.key >= Qt.Key_0 && event.key <= Qt.Key_9)))
            base.letterPressed(String.fromCharCode(event.key).toLowerCase(), (event.modifiers & Qt.AltModifier) !== 0);
        else return;
        event.accepted = true;
    }

    Keys.onReleased: event => {
        if (event.key === Qt.Key_Alt) base.altHeld = false;
        if (event.key === Qt.Key_Shift) base.shiftHeld = false;
    }

    // Tahoe 1:1 menu drop shadow (Gaussian sigma 7.5, dy +4, alpha 0.24 L / 0.30 D).
    RectangularShadow {
        z: -1
        anchors.fill: parent
        radius: 12
        blur: 18
        spread: 0.5
        offset: Qt.vector2d(0, 4)
        color: Qt.rgba(0, 0, 0, host.panelDarkMode ? 0.30 : 0.24)
    }

    LGlass {
        anchors.fill: parent
        dark: host.panelDarkMode
        cornerR: 12
        tint: GlassPolicy.mode === "frost" ? 0.58 : base.glassTint
    }

    Rectangle {
        anchors.fill: parent
        visible: !GlassPolicy.nativeLiquid
        radius: 12
        gradient: Gradient {
            GradientStop { position: 0.0; color: base.gradientTop }
            GradientStop { position: 1.0; color: base.gradientBottom }
        }
        border.width: 1
        border.color: base.overlayBorder
    }

    // Tahoe 1px outer outline (dark ~0.87, light ~0.20) + 1px inner glass rim.
    Rectangle {
        z: 2
        anchors.fill: parent
        anchors.margins: -1
        radius: 13
        color: "transparent"
        border.width: 1
        border.color: host.panelDarkMode ? Qt.rgba(0, 0, 0, 0.87) : Qt.rgba(0, 0, 0, 0.20)
    }

    Rectangle {
        z: 2
        anchors.fill: parent
        radius: 12
        color: "transparent"
        border.width: 1
        border.color: host.panelDarkMode ? Qt.rgba(1, 1, 1, 0.24) : Qt.rgba(1, 1, 1, 0.45)
    }

    Item {
        id: body
        z: 3
        anchors.fill: parent
    }
}
