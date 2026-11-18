import QtQuick
import Quickshell

Item {
    property color color: "transparent"
    property var screen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
}
