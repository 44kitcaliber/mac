import QtQuick

Text {
    id: root

    property string url: ""
    property string description: ""

    signal clicked

    function activate() {
        if (url !== "")
            Qt.openUrlExternally(url);
        clicked();
    }

    activeFocusOnTab: true
    opacity: enabled ? 1 : 0.45
    color: Theme.accent
    font.family: Theme.fontForWeight(Font.Normal)
    font.underline: mouseArea.containsMouse || activeFocus

    Accessible.role: Accessible.Link
    Accessible.name: text
    Accessible.description: description
    Accessible.focusable: true
    Accessible.focused: activeFocus
    Accessible.onPressAction: activate()

    Keys.onReturnPressed: event => {
        activate();
        event.accepted = true;
    }

    Keys.onEnterPressed: event => {
        activate();
        event.accepted = true;
    }

    Keys.onSpacePressed: event => {
        activate();
        event.accepted = true;
    }

    MouseArea {
        id: mouseArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            root.forceActiveFocus();
            root.activate();
        }
    }

    FocusRing { target: root }
}
