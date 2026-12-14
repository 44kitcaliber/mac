import QtQuick

Column {
    id: section
    property string title: ""
    property string subtitle: ""
    property string footer: ""
    property alias headerAccessory: accessory.data
    default property alias content: card.content
    width: parent ? parent.width : 0
    spacing: 10
    topPadding: section.title !== "" && section.y > 0.5 ? 20 : 0

    Item {
        visible: section.title !== ""
        width: parent.width
        height: headerLabel.implicitHeight
        Label {
            id: headerLabel
            header: true
            text: section.title
            topPadding: 0
            width: parent.width - accessory.width
        }
        Item {
            id: accessory
            anchors.right: parent.right
            anchors.rightMargin: Theme.control.inset
            anchors.verticalCenter: parent.verticalCenter
            width: childrenRect.width
            height: childrenRect.height
        }
    }
    Label {
        visible: section.subtitle !== ""
        text: section.subtitle
        topPadding: 0
        width: parent.width
    }
    Card {
        id: card
        width: section.width
    }
    Label {
        visible: section.footer !== ""
        text: section.footer
        topPadding: 0
        width: parent.width
    }
}
