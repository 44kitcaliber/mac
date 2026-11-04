pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic as QQC

QQC.ComboBox {
    id: root

    property var options: []
    property string label: ""
    property string description: ""

    implicitWidth: 180
    implicitHeight: Theme.size.regular
    activeFocusOnTab: true
    model: options

    font.family: Theme.fontForWeight(Font.Normal)
    font.pixelSize: Theme.type.body
    palette.window: Theme.colors.card
    palette.mid: Theme.colors.sep

    Accessible.role: Accessible.ComboBox
    Accessible.name: root.label !== "" ? root.label : "Options"
    Accessible.description: root.description
    Accessible.focusable: true
    Accessible.focused: root.activeFocus
    Accessible.onPressAction: root.popup.open()

    background: Rectangle {
        implicitWidth: 180
        implicitHeight: Theme.size.regular
        radius: Theme.control.radius
        color: Theme.colors.field
        border.width: 1
        border.color: root.activeFocus ? Theme.accent : Theme.colors.sep
    }

    contentItem: Text {
        leftPadding: Theme.control.inset
        rightPadding: 24
        text: root.displayText
        font: root.font
        color: Theme.colors.text
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    indicator: Text {
        x: root.width - width - Theme.control.inset
        y: (root.height - height) / 2
        text: "\u2304"
        font: root.font
        color: Theme.colors.text2
        verticalAlignment: Text.AlignVCenter
    }

    delegate: QQC.ItemDelegate {
        id: itemDelegate
        required property int index

        width: root.popup.width
        highlighted: root.highlightedIndex === index

        contentItem: Text {
            text: root.textAt(itemDelegate.index)
            font: root.font
            color: Theme.colors.text
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
        }

        background: Rectangle {
            radius: Theme.control.iconRadius
            color: itemDelegate.highlighted || itemDelegate.hovered ? Theme.colors.hover : "transparent"
        }
    }
}
