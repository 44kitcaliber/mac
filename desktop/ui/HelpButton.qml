import QtQuick

Item {
    id: h
    property string url: ""
    property string label: "Help"
    signal clicked()
    width: Theme.control.helpButton
    height: Theme.control.helpButton
    opacity: enabled ? 1 : 0.45

    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: h.label
    Accessible.focusable: true
    Accessible.focused: h.activeFocus
    Accessible.onPressAction: h.activate()
    function activate() {
        if (h.url !== "") Qt.openUrlExternally(h.url);
        h.clicked();
    }

    Rectangle {
        id: disc
        anchors.fill: parent
        radius: width / 2
        color: ma.pressed ? Theme.colors.buttonPressed : Theme.colors.button
        border.width: 1
        border.color: Theme.colors.buttonBorder
    }
    Text {
        anchors.centerIn: parent
        text: "?"
        color: Theme.colors.text
        font.family: Theme.fontForWeight(Font.Medium)
        font.weight: Font.Medium
        font.pixelSize: 15
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: { h.forceActiveFocus(); h.activate(); }
    }
    FocusRing { target: h; margin: -3; radius: h.width / 2 + 3; lineWidth: 2; ringOpacity: 0.8 }
    Keys.onReturnPressed: h.activate()
    Keys.onSpacePressed: h.activate()
}
