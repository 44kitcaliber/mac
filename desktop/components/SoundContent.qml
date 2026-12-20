import QtQuick
import UI
import Lerp.Core

Column {
    id: soundCol
    required property var host
    required property var panel
    property var pp: null
    property var gx: null

    readonly property string boldFont: host.fontForWeight(Font.Bold, pp.fam)
    readonly property string demiFont: host.fontForWeight(Font.DemiBold, pp.fam)
    readonly property string normalFont: host.fontForWeight(Font.Normal, pp.fam)
    readonly property color labelCol: pp.dark ? Qt.rgba(1, 1, 1, 0.90) : Qt.rgba(0, 0, 0, 0.85)
    readonly property color sepCol: pp.dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.08)
    readonly property color rowHoverCol: pp.dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.075)

    width: parent ? parent.width : 296
    spacing: 0

    Item {
        width: parent.width
        height: 24
        Text {
            x: 9
            anchors.verticalCenter: parent.verticalCenter
            text: I18n.tr("Sound")
            color: soundCol.labelCol
            font.family: soundCol.demiFont
            font.pixelSize: 13
            font.weight: Font.DemiBold
            renderType: Text.NativeRendering
        }
    }

    Item {
        width: parent.width
        height: 30
        CCSlider {
            t: pp
            gx: soundCol.gx
            alwaysShowKnob: true
            x: 4
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 8
            value: host.muted ? 0 : host.volume
            leftKind: "speaker"; leftLevel: host.volLevel
            rightKind: "speaker"; rightLevel: 3
            onMoved: v => host.setVolume(v)
        }
        MouseArea {
            x: 4
            width: 26; height: parent.height
            onClicked: host.toggleMute()
        }
    }

    Item { width: 1; height: 6 }
    Rectangle { x: 9; width: parent.width - 18; height: 1; color: soundCol.sepCol }

    Item {
        width: parent.width
        height: 24
        Text {
            x: 9
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 3
            text: I18n.tr("Output")
            color: pp.dark ? Qt.rgba(1, 1, 1, 0.58) : Qt.rgba(0, 0, 0, 0.55)
            font.family: soundCol.demiFont
            font.pixelSize: 12
            font.weight: Font.DemiBold
            renderType: Text.NativeRendering
        }
    }

    Flickable {
        id: outFlick
        visible: host.audioOutputs.length > 0
        width: parent.width
        height: Math.min(outList.height, 220)
        contentWidth: width
        contentHeight: outList.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: outList
            width: outFlick.width
            spacing: 2

            Repeater {
                model: host.audioOutputs
                delegate: Item {
                    id: outRow
                    required property var modelData
                    readonly property var parts: host.audioSplit(modelData.description || modelData.name)
                    readonly property bool selected: !!host.sink && host.sink.id === modelData.id
                    width: outList.width
                    height: 32

                    Rectangle { anchors.fill: parent; radius: 8; color: soundCol.rowHoverCol; visible: oma.containsMouse }
                    Rectangle {
                        x: 9
                        anchors.verticalCenter: parent.verticalCenter
                        width: 26; height: 26; radius: 13
                        color: outRow.selected ? host.accent : (pp.dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.08))
                        Behavior on color { ColorAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
                        BarGlyph {
                            anchors.centerIn: parent
                            width: 14; height: 14
                            kind: host.audioKind(outRow.modelData, true)
                            level: 3
                            color: outRow.selected ? "#FFFFFF" : soundCol.labelCol
                        }
                    }
                    Text {
                        x: 43
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 43 - 12
                        elide: Text.ElideRight
                        text: outRow.parts[0]
                        color: soundCol.labelCol
                        font.family: soundCol.normalFont
                        font.pixelSize: 13
                        font.weight: Font.Normal
                        renderType: Text.NativeRendering
                    }
                    MouseArea {
                        id: oma
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: host.chooseAudio(outRow.modelData)
                    }
                }
            }
        }
    }

    Text {
        visible: host.audioOutputs.length === 0
        width: parent.width
        height: 32
        leftPadding: 8
        verticalAlignment: Text.AlignVCenter
        text: I18n.tr("No output devices")
        color: pp.fg2
        font.family: soundCol.normalFont
        font.pixelSize: 12
    }

    PopoverSettingsFooter {
        width: parent.width
        host: soundCol.host
        panel: soundCol.panel
        pp: soundCol.pp
        fontFamily: soundCol.normalFont
        label: I18n.tr("Sound Settings\u2026")
        settingsPage: "sound"
    }
}
