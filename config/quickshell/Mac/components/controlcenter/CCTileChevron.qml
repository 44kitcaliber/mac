import QtQuick
import UI
import ".."

BarGlyph {
    id: chev

    property bool active: false

    width: 11
    height: 11
    kind: "chevR"
    opacity: chev.active ? 0.85 : 0
    transform: Translate {
        x: chev.active ? 0 : -5
        Behavior on x {
            NumberAnimation {
                duration: Theme.base
                easing.type: Easing.OutCubic
            }
        }
    }
    Behavior on opacity {
        NumberAnimation {
            duration: Theme.base
            easing.type: Easing.OutCubic
        }
    }
}
