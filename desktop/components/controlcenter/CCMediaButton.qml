import QtQuick
import ".."

Item {
    id: btn

    required property string kind
    required property color fg

    signal clicked

    width: 30
    height: 28

    BarGlyph {
        anchors.centerIn: parent
        width: 20
        height: 20
        kind: btn.kind
        color: btn.fg
        scale: btnMa.pressed ? 0.86 : 1.0
        Behavior on scale {
            NumberAnimation {
                duration: 230
                easing.type: Easing.OutBack
                easing.overshoot: 3.2
            }
        }
    }

    MouseArea {
        id: btnMa
        anchors.fill: parent
        enabled: btn.enabled
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: btn.clicked()
    }
}
