import QtQuick
import UI

Item {
    id: pill

    required property var t
    required property var gx
    property string text: ""
    property bool strong: false
    signal clicked

    width: label.implicitWidth + 24
    height: 24

    GGlass {
        anchors.fill: parent
        gx: pill.gx
        cornerR: 12
    }

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: pill.gx.dark ? "#ffffff" : "#000000"
        opacity: ma.pressed ? 0.14 : (ma.containsMouse ? 0.08 : 0)
        Behavior on opacity {
            NumberAnimation {
                duration: Theme.fast
            }
        }
    }

    CornerBorder {
        z: 2
        anchors.fill: parent
        cornerR: 12
        dark: pill.gx.dark
        tint: pill.gx.borderTint
        amount: pill.gx.borderAmount
        lineW: 1.0
        capsuleRim: true
    }

    Text {
        id: label
        anchors.centerIn: parent
        text: pill.text
        color: (pill.strong || ma.containsMouse) ? pill.t.fg : pill.t.fg2
        font.pixelSize: 12
        font.family: Theme.fontForWeight(pill.strong ? Font.DemiBold : Font.Normal, pill.t.fam)
        font.weight: pill.strong ? Font.DemiBold : Font.Normal
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: pill.clicked()
    }
}
