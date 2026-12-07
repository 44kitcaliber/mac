import QtQuick

Item {
    property bool frosted
    property bool dark
    property real shadowDark
    property real shadowLight
    property real k: 1
    property real radius
    property real bodyH
    property real tailW
    property real tailH
    property real tailTipR
    property real tailX
    height: bodyH + tailH
}
