import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: dismissWin

    required property var screenInfo
    required property string layerNamespace
    property var panel: null
    property bool active: false
    property bool ignoreExclusion: false

    signal dismissed()

    screen: screenInfo
    anchors { left: true; right: true; top: true; bottom: true }
    color: "transparent"
    visible: active

    exclusionMode: ignoreExclusion ? ExclusionMode.Ignore : ExclusionMode.Normal
    exclusiveZone: 0

    WlrLayershell.namespace: layerNamespace
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: {
            if (dismissWin.panel) dismissWin.panel.pop = "";
            dismissWin.dismissed();
        }
    }
}
