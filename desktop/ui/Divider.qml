import QtQuick

Rectangle {
    id: rule

    property real inset: 0

    x: inset
    width: parent ? Math.max(0, parent.width - inset * 2) : 0
    implicitHeight: 1
    height: 1
    color: Theme.colors.sep
    Accessible.ignored: true
}
