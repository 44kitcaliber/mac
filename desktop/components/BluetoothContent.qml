import QtQuick
import UI
import Lerp.Core

Item {
    id: content

    required property var host
    required property var panel
    property var pp: null

    readonly property var devices: content.host.btDevices || []
    readonly property string boldFont: content.host.fontForWeight(Font.Bold, content.pp.fam)
    readonly property string demiFont: content.host.fontForWeight(Font.DemiBold, content.pp.fam)
    readonly property string normalFont: content.host.fontForWeight(Font.Normal, content.pp.fam)
    readonly property color labelCol: content.pp.dark ? Qt.rgba(1, 1, 1, 0.90) : Qt.rgba(0, 0, 0, 0.85)
    readonly property color sepCol: content.pp.dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.08)
    readonly property color rowHoverCol: content.pp.dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.075)

    width: parent ? parent.width : 296
    implicitHeight: blocks.implicitHeight
    height: implicitHeight

    Column {
        id: blocks
        width: content.width
        spacing: 0

        Item {
            width: blocks.width
            height: 30

            Text {
                x: 9
                anchors.verticalCenter: parent.verticalCenter
                text: I18n.tr("Bluetooth")
                color: content.labelCol
                font.family: content.demiFont
                font.pixelSize: 13
                font.weight: Font.DemiBold
                renderType: Text.NativeRendering
            }

            PSwitch {
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                host: content.host
                t: content.pp
                checked: content.host.btOn
                onToggled: content.host.toggleBt()
            }
        }

        Item { width: 1; height: 5 }
        Rectangle { x: 9; width: blocks.width - 18; height: 1; color: content.sepCol }

        Item {
            visible: content.host.btOn && content.devices.length > 0
            width: blocks.width
            height: 24

            Text {
                x: 8
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 3
                text: I18n.tr("Devices")
                color: content.pp.fg2
                font.family: content.demiFont
                font.pixelSize: 12
                font.weight: Font.DemiBold
                renderType: Text.NativeRendering
            }
        }

        ListView {
            visible: content.host.btOn && content.devices.length > 0
            width: blocks.width
            height: Math.min(contentHeight, 240)
            clip: true
            spacing: 2
            model: content.devices
            contentWidth: width
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick

            delegate: Item {
                id: row
                required property var modelData
                width: ListView.view.width
                height: 32

                readonly property bool busy: content.host.btBusy === modelData.mac
                readonly property bool hovered: rowMouse.containsMouse

                Rectangle {
                    anchors.fill: parent
                    radius: 8
                    color: content.rowHoverCol
                    visible: row.hovered && !row.busy
                }

                Rectangle {
                    x: 9
                    anchors.verticalCenter: parent.verticalCenter
                    width: 26; height: 26; radius: 13
                    color: row.modelData.connected ? content.host.accent : (content.pp.dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.08))
                    BarGlyph {
                        anchors.centerIn: parent
                        width: 14; height: 14
                        kind: row.modelData.icon || "bluetooth"
                        color: row.modelData.connected ? "#FFFFFF" : content.labelCol
                    }
                }

                Text {
                    x: 43
                    width: Math.max(0, row.width - 43 - (statusText.visible ? statusText.implicitWidth + 18 : 12))
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.name || row.modelData.mac
                    color: content.labelCol
                    elide: Text.ElideRight
                    wrapMode: Text.NoWrap
                    font.family: content.normalFont
                    font.pixelSize: 13
                    font.weight: Font.Normal
                    renderType: Text.NativeRendering
                }

                Text {
                    id: statusText
                    visible: text !== ""
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    wrapMode: Text.NoWrap
                    text: {
                        if (row.busy) {
                            if (content.host.btBusyAction === "forget") return I18n.tr("Removing\u2026");
                            if (content.host.btBusyAction === "disconnect") return I18n.tr("Disconnecting\u2026");
                            return I18n.tr("Connecting\u2026");
                        }
                        if (row.modelData.connected && row.modelData.battery >= 0)
                            return row.modelData.battery + "%";
                        return "";
                    }
                    color: content.pp.fg2
                    font.family: content.normalFont
                    font.pixelSize: 12
                    renderType: Text.NativeRendering
                }

                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !row.busy
                    onClicked: content.host.connectBt(row.modelData.mac, row.modelData.connected)
                }
            }
        }

        Text {
            visible: content.host.btError !== ""
            width: blocks.width
            leftPadding: 8; rightPadding: 8
            topPadding: 3; bottomPadding: 3
            text: content.host.btError
            color: "#FF6961"
            wrapMode: Text.WordWrap
            font.family: content.normalFont
            font.pixelSize: 12
        }

        PopoverSettingsFooter {
            width: blocks.width
            host: content.host
            panel: content.panel
            pp: content.pp
            fontFamily: content.normalFont
            showDivider: content.host.btOn && content.devices.length > 0
            label: I18n.tr("Bluetooth Settings\u2026")
            settingsPage: "bluetooth"
        }
    }
}
