import QtQuick
import ".."
import Lerp.Core

Column {
    id: section

    required property var controls
    required property var t
    required property var gx
    required property string demiFont
    property bool editing: false

    signal controlAdded(string controlId)

    spacing: 8
    visible: editing && addRep.count > 0

    Text {
        x: 4
        text: I18n.tr("Add Controls")
        color: section.t.fg2
        font.family: section.demiFont
        font.pixelSize: 12
        font.weight: Font.DemiBold
    }

    Grid {
        width: parent.width
        columns: 2
        columnSpacing: 12
        rowSpacing: 10

        Repeater {
            id: addRep
            model: section.editing ? section.controls : []

            CCTile {
                id: addCard
                required property var modelData
                width: (section.width - 12) / 2
                height: 48
                radius: 24
                t: section.t
                gx: section.gx
                clickable: true
                onClicked: section.controlAdded(modelData.id)

                Rectangle {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    width: 28
                    height: 28
                    radius: 14
                    color: section.t.dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.10)
                    BarGlyph {
                        anchors.centerIn: parent
                        width: 15
                        height: 15
                        kind: addCard.modelData.glyph || "cc"
                        color: addCard.fg
                    }
                }

                Text {
                    x: 44
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 44 - 22
                    text: I18n.tr(addCard.modelData.label || addCard.modelData.title || addCard.modelData.id)
                    color: addCard.fg
                    font.family: section.demiFont
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: 9
                    anchors.verticalCenter: parent.verticalCenter
                    width: 16
                    height: 16
                    radius: 8
                    color: section.t.dark ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(0, 0, 0, 0.12)
                    Rectangle { anchors.centerIn: parent; width: 8; height: 1.6; radius: 0.8; color: addCard.fg }
                    Rectangle { anchors.centerIn: parent; width: 1.6; height: 8; radius: 0.8; color: addCard.fg }
                }
            }
        }
    }
}
