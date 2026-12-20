import QtQuick
import QtQuick.Effects
import UI

Item {
    id: pop

    required property var host
    required property var panel
    required property var barPal
    required property string popKey
    property real anchorOffset: 14
    property real minHeight: 76
    property real fallbackHeight: 76
    property bool clampToPanelHeight: false
    property Component bodyComponent: null

    readonly property alias glassCtx: popGlass.ctx

    // Latch anchor X on open so another popover writing menuX cannot shift the fade-out.
    property real mx: 0
    z: 10

    readonly property bool shown: panel.pop === popKey
    readonly property real ps: panel.barPopupScale !== undefined ? panel.barPopupScale : host.barPopupScale
    readonly property int barH: panel.barH !== undefined ? panel.barH : host.barH
    readonly property real fullW: 308
    property bool altHeld: false
    readonly property real contentH: (contentLoader.item ? (contentLoader.item.implicitHeight || contentLoader.item.height) : fallbackHeight) + 12
    readonly property real rawH: clampToPanelHeight
        ? Math.min(Math.max(minHeight, contentH), panel.height - pop.barH - 40)
        : Math.max(minHeight, contentH)
    property real fullH: rawH
    Behavior on fullH {
        enabled: pop.shown && pop.fadeT > 0.9
        NumberAnimation { duration: Theme.slow; easing.type: Easing.OutQuint }
    }

    property real fadeT: 0
    Component.onCompleted: {
        if (shown) { mx = panel.menuX; fadeT = 1; }
    }
    onShownChanged: {
        if (shown) { mx = panel.menuX; forceActiveFocus(); }
        else altHeld = false;
        if (Theme.reduceMotion) {
            openAnim.stop(); closeAnim.stop();
            fadeT = shown ? 1 : 0;
        } else if (shown) {
            closeAnim.stop();
            openAnim.restart();
        } else {
            openAnim.stop();
            closeAnim.restart();
        }
    }
    NumberAnimation { id: openAnim; target: pop; property: "fadeT"; to: 1; duration: Theme.base; easing.type: Easing.OutQuint }
    NumberAnimation { id: closeAnim; target: pop; property: "fadeT"; to: 0; duration: Theme.fast; easing.type: Easing.OutCubic }

    width: fullW
    height: fullH
    x: Math.round(Math.max(6, Math.min(panel.width - fullW * ps - 13, mx + anchorOffset - fullW * ps / 2)))
    y: pop.barH + 1
    opacity: fadeT
    visible: fadeT > 0.005
    scale: ps
    transformOrigin: Item.TopLeft
    focus: shown

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Alt || (event.modifiers & Qt.AltModifier)) pop.altHeld = true;
        if (event.key === Qt.Key_Escape) { pop.panel.pop = ""; event.accepted = true; }
    }
    Keys.onReleased: event => {
        if (event.key === Qt.Key_Alt) pop.altHeld = false;
    }

    PopGlassCtx { id: popGlass; host: pop.host }
    Item {
        anchors.fill: parent
        transform: Translate { y: -(1 - pop.fadeT) * 5 }

        // Tahoe 1:1 popover drop shadow (Gaussian sigma 7.5, dy +4, alpha 0.24 L / 0.30 D).
        RectangularShadow {
            z: -1
            anchors.fill: parent
            radius: 16
            blur: 18
            spread: 0.5
            offset: Qt.vector2d(0, 4)
            color: Qt.rgba(0, 0, 0, popGlass.ctx.dark ? 0.30 : 0.24)
        }

        GGlass { anchors.fill: parent; gx: popGlass.ctx; cornerR: 16 }
        Rectangle {
            z: 2
            anchors.fill: parent
            anchors.margins: -1
            radius: 17
            color: "transparent"
            border.width: 1
            border.color: popGlass.ctx.dark ? Qt.rgba(0, 0, 0, 0.87) : Qt.rgba(0, 0, 0, 0.20)
        }
        Rectangle {
            z: 2
            anchors.fill: parent
            radius: 16
            color: "transparent"
            border.width: 1
            border.color: popGlass.ctx.dark ? Qt.rgba(1, 1, 1, 0.24) : Qt.rgba(1, 1, 1, 0.45)
        }
        MouseArea { z: 1; anchors.fill: parent; acceptedButtons: Qt.AllButtons }

        Item {
            z: 3
            anchors.fill: parent
            anchors.margins: 1
            clip: true
            Loader {
                id: contentLoader
                active: pop.shown || pop.visible
                x: 5; y: 5
                width: pop.fullW - 12
                sourceComponent: pop.bodyComponent
            }
        }
    }
}
