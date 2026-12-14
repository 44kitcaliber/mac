import QtQuick

Rectangle {
    id: root

    property string text: ""
    property string variant: "accent"
    property var tone: undefined
    readonly property color resolvedTone: tone || Theme.tone(variant)

    implicitWidth: metrics.advanceWidth + 12
    implicitHeight: Theme.size.tag
    width: implicitWidth
    height: implicitHeight
    radius: height / 2
    color: Qt.rgba(resolvedTone.r, resolvedTone.g, resolvedTone.b, 0.16)

    Accessible.role: Accessible.StaticText
    Accessible.name: text
    Accessible.description: variant

    TextMetrics {
        id: metrics
        font: label.font
        text: root.text
    }

    Text {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: root.resolvedTone
        font.pixelSize: Theme.type.caption
        font.weight: Font.DemiBold
        font.family: Theme.fontForWeight(Font.DemiBold)
        Accessible.ignored: true
    }
}
