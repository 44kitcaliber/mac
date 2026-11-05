import QtQuick

Item {
    id: rb
    property bool checked: false
    property string text: ""
    property string description: ""
    signal clicked()
    implicitWidth: dot.width + (rb.text !== "" ? 6 + lbl.implicitWidth : 0)
    implicitHeight: Math.max(dot.height, lbl.implicitHeight)
    width: implicitWidth
    height: implicitHeight
    opacity: enabled ? 1 : 0.45

    activeFocusOnTab: true
    Accessible.role: Accessible.RadioButton
    Accessible.name: rb.text !== "" ? rb.text : "Option"
    Accessible.description: rb.description
    Accessible.checkable: true
    Accessible.checked: rb.checked
    Accessible.focusable: true
    Accessible.focused: rb.activeFocus
    Accessible.onPressAction: rb.clicked()

    Rectangle {
        id: dot
        width: 14; height: 14; radius: 7
        anchors.verticalCenter: parent.verticalCenter
        color: rb.checked ? Theme.accent : Theme.colors.switchOff
        border.width: rb.checked ? 0 : 1
        border.color: Theme.colors.buttonBorder
        Rectangle {
            visible: rb.checked
            anchors.centerIn: parent
            width: 6; height: 6; radius: 3
            color: Theme.readableOn(Theme.accent)
        }
    }
    Text {
        id: lbl
        visible: rb.text !== ""
        x: dot.width + 6
        anchors.verticalCenter: parent.verticalCenter
        text: rb.text
        color: Theme.colors.text
        font.family: Theme.fontForWeight(Font.Normal)
        font.pixelSize: Theme.type.body
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: { rb.forceActiveFocus(); rb.clicked(); }
    }
    FocusRing { target: dot; margin: -2; radius: 9; lineWidth: 2; ringOpacity: 0.8; visible: rb.activeFocus }
    Keys.onSpacePressed: rb.clicked()
}
