import QtQuick

Rectangle {
    id: pop

    default property alias content: popCol.data
    property real spacing: 2
    property bool darkMode: false

    z: 9
    radius: 14
    color: darkMode ? Qt.rgba(0.16, 0.16, 0.18, 0.94) : Qt.rgba(0.97, 0.97, 0.98, 0.96)
    border.width: 1
    border.color: darkMode ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.10)

    Column {
        id: popCol
        x: 6
        y: 6
        width: parent.width - 12
        spacing: pop.spacing
    }
}
