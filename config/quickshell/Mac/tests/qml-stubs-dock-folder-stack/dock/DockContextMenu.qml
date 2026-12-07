import QtQuick

Item {
    property var host
    property bool open
    property var menuModel
    property real menuCx
    property real menuIconTop
    property real panelWidth
    property real fallbackY
    property real shadowDark
    property real shadowLight
    signal dismissed()
}
