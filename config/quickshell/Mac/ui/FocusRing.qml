import QtQuick

Item {
    id: root

    property Item target: null
    property real margin: -2
    property real radius: 10
    property real lineWidth: 2
    property real ringOpacity: 0.8
    property color color: Theme.accent

    z: 1000
    enabled: false
    visible: target ? target.activeFocus : false
    x: margin
    y: margin
    width: parent ? Math.max(0, parent.width - 2 * margin) : 0
    height: parent ? Math.max(0, parent.height - 2 * margin) : 0

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        opacity: root.ringOpacity
        border.width: root.lineWidth
        border.color: root.color
        antialiasing: true
    }
}
