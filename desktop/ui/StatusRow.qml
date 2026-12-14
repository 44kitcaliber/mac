import QtQuick

Item {
    id: root

    property string title: ""
    property string subtitle: ""
    property string variant: "neutral"
    property bool busy: false
    property string iconSource: ""
    property string iconName: ""
    default property alias action: actionSlot.data

    readonly property color tone: Theme.tone(variant)
    readonly property bool hasIcon: iconSource !== "" || iconName !== ""

    width: parent ? parent.width : 0
    implicitHeight: Math.max(Theme.control.row, textCol.height + 20, actionSlot.height + 20)
    height: implicitHeight

    Accessible.role: variant === "warning" || variant === "danger" ? Accessible.AlertMessage : Accessible.StaticText
    Accessible.name: title || subtitle || (busy ? "Loading" : "")
    Accessible.description: title !== "" ? subtitle : ""
    Accessible.ignored: title === "" && subtitle === "" && !busy

    Item {
        id: leadSlot
        x: Theme.control.inset
        width: 18
        height: 18
        anchors.verticalCenter: parent.verticalCenter

        Spinner {
            anchors.centerIn: parent
            size: 16
            color: root.tone
            visible: root.busy
            running: visible
            Accessible.ignored: true
        }

        Icon {
            anchors.fill: parent
            source: root.iconSource
            name: root.iconName
            visible: !root.busy && root.hasIcon
        }

        Rectangle {
            anchors.centerIn: parent
            width: 8
            height: 8
            radius: 4
            color: root.tone
            visible: !root.busy && !root.hasIcon
        }
    }

    Column {
        id: textCol
        anchors.left: leadSlot.right
        anchors.leftMargin: Theme.control.inset
        anchors.right: actionSlot.left
        anchors.rightMargin: actionSlot.width > 0 ? Theme.space.sm : 0
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            text: root.title
            visible: text !== ""
            color: Theme.colors.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.type.body
            wrapMode: Text.Wrap
            Accessible.ignored: true
        }

        Text {
            width: parent.width
            text: root.subtitle
            visible: text !== ""
            color: Theme.colors.text2
            font.family: Theme.fontFamily
            font.pixelSize: Theme.type.small
            wrapMode: Text.Wrap
            Accessible.ignored: true
        }
    }

    Item {
        id: actionSlot
        anchors.right: parent.right
        anchors.rightMargin: Theme.control.inset
        anchors.verticalCenter: parent.verticalCenter
        width: childrenRect.width
        height: childrenRect.height
    }
}
