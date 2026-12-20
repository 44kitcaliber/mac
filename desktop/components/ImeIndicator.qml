import QtQuick
import UI
import Lerp.Core

// Optional fcitx5 indicator in the menu bar. Left-click opens the Tahoe-style
// Input Source dropdown; wheel or right-click quick-cycles input methods.
Item {
    id: root
    required property var host
    required property var barPal
    property var panel: null
    property var barBg: null

    readonly property bool active: !!panel && panel.pop === "ime"
    readonly property int badgeW: Math.max(22, badgeText.implicitWidth + 8)
    readonly property int contentW: badgeW + (host.imeShowName ? (6 + nameText.implicitWidth) : 0)

    visible: host.imeAvailable
    width: host.imeAvailable ? (contentW + 16) : 0
    height: 30
    activeFocusOnTab: host.imeAvailable
    Accessible.role: Accessible.Button
    Accessible.name: I18n.tr("Input method") + ": " + root.host.imeDisplayName
    Accessible.focusable: true
    Accessible.focused: root.activeFocus
    Accessible.onPressAction: root.activate()
    Keys.onReturnPressed: root.activate()
    Keys.onEnterPressed: root.activate()
    Keys.onSpacePressed: root.activate()

    function activate() {
        if (panel && barBg) {
            var ax = root.mapToItem(barBg, 0, 0).x;
            panel.openPop("ime", ax);
        } else {
            root.host.toggleIme();
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: parent.width - 2
        height: 24
        radius: 12
        color: root.active
            ? root.host.accent
            : ((mouse.containsMouse || root.activeFocus) ? root.barPal.hover : "transparent")
    }

    Row {
        anchors.centerIn: parent
        spacing: 6

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: root.badgeW
            height: 16
            radius: 4.5
            color: root.active ? "#FFFFFF" : root.barPal.fg
            opacity: root.active ? 0.96 : 0.90

            Text {
                id: badgeText
                anchors.centerIn: parent
                text: root.host.imeLabel
                color: root.active
                    ? root.host.accent
                    : (root.barPal.dark ? "#16181c" : "#ffffff")
                font.family: root.host.fontForWeight(Font.DemiBold, root.barPal.fam)
                font.pixelSize: 11
                font.weight: Font.DemiBold
                renderType: Text.NativeRendering
            }
        }

        Text {
            id: nameText
            visible: root.host.imeShowName
            anchors.verticalCenter: parent.verticalCenter
            text: root.host.imeDisplayName
            color: root.active ? "#FFFFFF" : root.barPal.fg
            font.family: root.host.fontForWeight(Font.Normal, root.barPal.fam)
            font.pixelSize: 13
            font.weight: Font.Normal
            renderType: Text.NativeRendering
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: ev => {
            if (ev.button === Qt.RightButton) root.host.toggleIme();
            else root.activate();
        }
        onWheel: ev => {
            if (ev.angleDelta.y !== 0) root.host.toggleIme();
        }
    }
}
