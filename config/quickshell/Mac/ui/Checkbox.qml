import QtQuick

// Owner-owned checked state: emits toggled(!checked) without breaking bindings.
Item {
    id: cb
    property bool checked: false
    property string text: ""
    property string description: ""
    signal toggled(bool value)
    implicitWidth: box.width + (cb.text !== "" ? 6 + lbl.implicitWidth : 0)
    implicitHeight: Math.max(box.height, lbl.implicitHeight)
    width: implicitWidth
    height: implicitHeight
    opacity: enabled ? 1 : 0.45

    activeFocusOnTab: true
    Accessible.role: Accessible.CheckBox
    Accessible.name: cb.text !== "" ? cb.text : "Check box"
    Accessible.description: cb.description
    Accessible.checkable: true
    Accessible.checked: cb.checked
    Accessible.focusable: true
    Accessible.focused: cb.activeFocus
    Accessible.onPressAction: cb.toggled(!cb.checked)

    Rectangle {
        id: box
        width: 14; height: 14; radius: 3.5
        anchors.verticalCenter: parent.verticalCenter
        color: cb.checked ? Theme.accent : Theme.colors.switchOff
        border.width: cb.checked ? 0 : 1
        border.color: Theme.colors.buttonBorder
        Canvas {
            anchors.fill: parent
            visible: cb.checked
            property color ink: Theme.readableOn(Theme.accent)
            onInkChanged: requestPaint()
            onPaint: {
                var c = getContext("2d"); c.reset();
                c.strokeStyle = ink; c.lineWidth = 1.8; c.lineCap = "round"; c.lineJoin = "round";
                c.beginPath(); c.moveTo(3.4, 7.3); c.lineTo(6, 10); c.lineTo(10.8, 4); c.stroke();
            }
        }
    }
    Text {
        id: lbl
        visible: cb.text !== ""
        x: box.width + 6
        anchors.verticalCenter: parent.verticalCenter
        text: cb.text
        color: Theme.colors.text
        font.family: Theme.fontForWeight(Font.Normal)
        font.pixelSize: Theme.type.body
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: { cb.forceActiveFocus(); cb.toggled(!cb.checked); }
    }
    FocusRing { target: box; margin: -2; radius: box.radius + 2; lineWidth: 2; ringOpacity: 0.8; visible: cb.activeFocus }
    Keys.onSpacePressed: cb.toggled(!cb.checked)
}
