import QtQuick
import QtQuick.Controls
import QtQuick.Effects

Popup {
    id: root

    property color cardColor: Theme.colors.card
    property color borderColor: Theme.dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.10)
    property real cardRadius: Theme.control.cardRadius
    property real shadowBlur: 20
    property real shadowAlpha: Theme.dark ? 0.45 : 0.18
    property real enterScale: 0.94
    property real exitScale: 0.96
    property int enterScaleDuration: Theme.base
    property int exitDuration: Theme.slow

    margins: 8
    modal: false
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    enter: Transition {
        ParallelAnimation {
            NumberAnimation {
                property: "opacity"
                from: 0
                to: 1
                duration: Theme.base
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                property: "scale"
                from: root.enterScale
                to: 1.0
                duration: root.enterScaleDuration
                easing.type: Easing.OutCubic
            }
        }
    }

    exit: Transition {
        ParallelAnimation {
            NumberAnimation {
                property: "opacity"
                from: 1
                to: 0
                duration: root.exitDuration
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                property: "scale"
                from: 1.0
                to: root.exitScale
                duration: root.exitDuration
                easing.type: Easing.OutCubic
            }
        }
    }

    background: Item {
        RectangularShadow {
            anchors.fill: card
            radius: card.radius
            offset: Qt.vector2d(0, 6)
            blur: root.shadowBlur
            spread: 0
            color: Qt.rgba(0, 0, 0, root.shadowAlpha)
            cached: false
        }
        Rectangle {
            id: card
            anchors.fill: parent
            radius: root.cardRadius
            color: root.cardColor
            border.width: 1
            border.color: root.borderColor
        }
    }
}
