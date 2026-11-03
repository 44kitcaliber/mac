import QtQuick

Item {
    id: root

    property string icon: ""
    property string iconName: ""
    property string tip: ""
    property string description: ""
    property int iconSize: 0
    property string size: "regular"

    default property alias content: slot.data

    readonly property int controlSize: size === "small" ? Theme.size.iconSmall : (size === "large" ? Theme.size.large : Theme.size.regular)
    readonly property int effectiveIconSize: iconSize > 0 ? iconSize : (size === "small" ? 14 : (size === "large" ? 18 : 16))
    readonly property bool hasContent: slot.children.length > 0
    readonly property bool pressed: mouseArea.pressed

    signal clicked()

    implicitWidth: controlSize
    implicitHeight: controlSize
    opacity: enabled ? 1 : 0.45
    activeFocusOnTab: true

    Accessible.role: Accessible.Button
    Accessible.name: root.tip !== "" ? root.tip : (root.description !== "" ? root.description : "Button")
    Accessible.description: root.description
    Accessible.pressed: root.pressed
    Accessible.focusable: true
    Accessible.focused: root.activeFocus
    Accessible.onPressAction: root.clicked()

    Rectangle {
        anchors.fill: parent
        radius: Theme.control.iconRadius
        color: mouseArea.containsMouse || mouseArea.pressed ? Theme.colors.hover : "transparent"

        Behavior on color {
            ColorAnimation {
                duration: Theme.fast
            }
        }
    }

    Icon {
        anchors.centerIn: parent
        width: root.effectiveIconSize
        height: root.effectiveIconSize
        source: root.icon
        name: root.iconName
        visible: root.icon !== "" || root.iconName !== ""
    }

    Item {
        id: slot
        anchors.centerIn: parent
        width: childrenRect.width
        height: childrenRect.height
        visible: root.hasContent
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
        margin: -2
        radius: Theme.control.iconRadius + 2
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
