import QtQuick

Item {
    id: root

    property string label: ""
    property string subtitle: ""
    property string description: ""
    property bool selected: false
    property bool active: true
    property string badge: ""
    property string badgeVariant: "neutral"
    property bool pointerFocus: false
    property real textX: 39

    signal clicked()

    default property alias leading: leadingSlot.data
    property alias trailing: trailingSlot.data

    height: subtitle !== "" ? Theme.control.row : Theme.control.navHeight
    width: parent ? parent.width : 0
    opacity: enabled ? 1 : 0.45
    activeFocusOnTab: true

    Accessible.role: Accessible.PageTab
    Accessible.name: label
    Accessible.description: description !== "" ? description : subtitle
    Accessible.selected: selected
    Accessible.focusable: true
    Accessible.focused: activeFocus
    Accessible.onPressAction: clicked()

    onActiveFocusChanged: {
        if (!activeFocus)
            pointerFocus = false;
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            event.accepted = true;
            root.clicked();
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.control.navRadius
        color: root.selected
            ? (root.active ? Theme.accent : Theme.colors.ctrlSel)
            : (ma.containsMouse ? Theme.colors.hover : "transparent")
        Behavior on color { ColorAnimation { duration: Theme.fast } }
    }

    Item {
        id: leadingSlot
        x: 8
        anchors.verticalCenter: parent.verticalCenter
        width: childrenRect.width
        height: childrenRect.height
    }

    Column {
        x: root.textX
        width: Math.max(0, rightRow.x - root.textX - (rightRow.width > 0 ? Theme.space.sm : 0))
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
            width: parent.width
            text: root.label
            elide: Text.ElideRight
            maximumLineCount: 1
            font.pixelSize: Theme.type.nav
            font.weight: root.selected ? Font.DemiBold : Font.Medium
            font.family: Theme.fontForWeight(root.selected ? Font.DemiBold : Font.Medium)
            color: (root.selected && root.active) ? Theme.colors.selectedText : Theme.colors.text
            Accessible.ignored: true
        }

        Text {
            visible: root.subtitle !== ""
            width: parent.width
            text: root.subtitle
            elide: Text.ElideRight
            maximumLineCount: 1
            font.pixelSize: Theme.type.small
            font.family: Theme.fontFamily
            color: (root.selected && root.active) ? Theme.colors.selectedText : Theme.colors.text2
            opacity: (root.selected && root.active) ? 0.85 : 1
            Accessible.ignored: true
        }
    }

    Row {
        id: rightRow
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.space.xs

        Tag {
            visible: root.badge !== ""
            y: Math.round((rightRow.height - height) / 2)
            text: root.badge
            variant: root.badgeVariant
        }

        Item {
            id: trailingSlot
            visible: children.length > 0
            y: Math.round((rightRow.height - height) / 2)
            width: childrenRect.width
            height: childrenRect.height
        }
    }

    FocusRing {
        target: root
        radius: Theme.control.navRadius + 2
        visible: root.activeFocus && !root.pointerFocus
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: {
            root.pointerFocus = true;
            root.forceActiveFocus(Qt.MouseFocusReason);
        }
        onClicked: root.clicked()
    }
}
