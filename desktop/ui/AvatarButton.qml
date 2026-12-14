import QtQuick

Item {
    id: root

    property string source: ""
    property string fallback: ""
    property string tip: "Change picture"
    property int size: 84

    signal clicked()

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size
    activeFocusOnTab: true

    Accessible.role: Accessible.Button
    Accessible.name: root.tip
    Accessible.focusable: true
    Accessible.focused: root.activeFocus
    Accessible.onPressAction: root.clicked()

    Avatar {
        anchors.fill: parent
        source: root.source
        fallback: root.fallback
        size: root.size
        Accessible.ignored: true
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "black"
        opacity: mouseArea.containsMouse ? 0.35 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.fast
            }
        }
    }

    Rectangle {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: 24
        height: 24
        radius: 12
        color: Theme.accent
        border.width: 2
        border.color: Theme.colors.bg

        Rectangle {
            anchors.centerIn: parent
            width: 10
            height: 2
            radius: 1
            color: Theme.colors.onAccent
        }

        Rectangle {
            anchors.centerIn: parent
            width: 2
            height: 10
            radius: 1
            color: Theme.colors.onAccent
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            root.forceActiveFocus();
            root.clicked();
        }
    }

    FocusRing {
        target: root
        margin: -3
        radius: root.size / 2 + 3
    }

    Keys.onReturnPressed: event => {
        event.accepted = true;
        root.clicked();
    }

    Keys.onEnterPressed: event => {
        event.accepted = true;
        root.clicked();
    }

    Keys.onSpacePressed: event => {
        event.accepted = true;
        root.clicked();
    }
}
