import QtQuick
import UI

Item {
    id: mb

    required property string modeId
    required property string currentMode
    property bool reduceMotion: false

    readonly property bool active: currentMode === modeId
    property real slideY: active ? 0 : 6

    anchors.fill: parent
    opacity: active ? 1 : 0
    visible: opacity > 0.001
    transform: Translate {
        y: mb.slideY
    }

    Behavior on opacity {
        NumberAnimation {
            duration: mb.reduceMotion ? 0 : Theme.base
            easing.type: Easing.OutCubic
        }
    }

    Behavior on slideY {
        NumberAnimation {
            duration: mb.reduceMotion ? 0 : Theme.base
            easing.type: Easing.OutCubic
        }
    }
}
