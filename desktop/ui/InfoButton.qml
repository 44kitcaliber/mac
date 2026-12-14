import QtQuick

Item {
    id: ib
    property string label: "Details"
    property real size: 16
    signal clicked()
    width: size
    height: size
    opacity: enabled ? 1 : 0.45

    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: ib.label
    Accessible.focusable: true
    Accessible.focused: ib.activeFocus
    Accessible.onPressAction: ib.clicked()

    Canvas {
        id: art
        anchors.fill: parent
        property color ink: ma.pressed ? Theme.colors.text : Theme.colors.text2
        onInkChanged: requestPaint()
        onWidthChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"); c.reset();
            var s = width / 16;
            c.scale(s, s);
            c.strokeStyle = ink; c.fillStyle = ink; c.lineWidth = 1.2;
            c.beginPath(); c.arc(8, 8, 7, 0, Math.PI * 2); c.stroke();
            c.beginPath(); c.arc(8, 4.9, 0.95, 0, Math.PI * 2); c.fill();
            c.lineWidth = 1.5; c.lineCap = "round";
            c.beginPath(); c.moveTo(8, 7.2); c.lineTo(8, 11.6); c.stroke();
        }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        anchors.margins: -4
        cursorShape: Qt.PointingHandCursor
        onClicked: { ib.forceActiveFocus(); ib.clicked(); }
    }
    FocusRing { target: ib; margin: -2; radius: ib.width / 2 + 2; lineWidth: 2; ringOpacity: 0.8 }
    Keys.onReturnPressed: ib.clicked()
    Keys.onSpacePressed: ib.clicked()
}
