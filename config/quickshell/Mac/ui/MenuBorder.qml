import QtQuick

Item {
    id: root

    property color tint: Theme.glassBorder
    property bool dark: true
    property real cornerR: 14
    property real amount: 1
    property bool outline: true

    anchors.fill: parent
    visible: !Theme.glassCompositorRim

    Behavior on tint {
        ColorAnimation {
            duration: Theme.slow
            easing.type: Easing.OutCubic
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -1
        radius: root.cornerR + 1
        color: "transparent"
        visible: root.outline
        border.width: 1
        border.color: Qt.rgba(0, 0, 0, (root.dark ? 0.42 : 0.14) * root.amount)
    }

    Rectangle {
        anchors.fill: parent
        radius: root.cornerR
        color: "transparent"
        border.width: 1.25
        border.color: Qt.rgba(root.tint.r, root.tint.g, root.tint.b, (root.dark ? 0.16 : 0.12) * root.amount)
    }
}
