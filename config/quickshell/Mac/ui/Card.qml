import QtQuick

Rectangle {
    id: root

    default property alias content: stack.data

    property int padding: 0
    property int spacing: 0

    width: parent ? parent.width : 0
    height: stack.implicitHeight + 2 * padding

    color: Theme.colors.card
    radius: Theme.control.cardRadius
    border.width: 1
    border.color: Theme.colors.cardBorder

    Column {
        id: stack
        x: root.padding
        y: root.padding
        width: root.width - 2 * root.padding
        spacing: root.spacing
    }
}
