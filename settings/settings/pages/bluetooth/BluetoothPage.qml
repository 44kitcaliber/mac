import QtQuick
import UI
import Quickshell.Io
import "../.."
import Lerp.Core.I18n

PageBase {
    id: page
    title: I18n.tr("Bluetooth")
    description: I18n.tr("Pair headphones, mice, keyboards and other devices.")
    helpUrl: "https://wiki.archlinux.org/title/Bluetooth"
    unavailable: bar ? !bar.btPresent : false
    unavailableWg: "bluetooth"
    unavailableTitle: I18n.tr("No Bluetooth Adapter Found")
    unavailableSubtitle: I18n.tr("Plug in a Bluetooth adapter to pair and connect devices")
    footerRight: [
        Button {
            visible: page.bar && page.bar.btOn
            text: I18n.tr("Scan Again")
            enabled: page.bar && page.bar.btOn && !page.bar.btScanning
            onClicked: if (page.bar) page.bar.scanBt()
        }
    ]

    readonly property var bar: ctx ? ctx.bar : null
    readonly property var allDevs: bar ? bar.btDevices : []
    readonly property var myDevs: allDevs.filter(d => d.paired || d.connected)
    readonly property var nearby: allDevs.filter(d => !d.paired && !d.connected)
    property string hostName: ""

    FileView {
        path: "/etc/hostname"
        printErrors: false
        onLoaded: {
            var h = String(text() || "").trim();
            if (h !== "") page.hostName = h;
        }
    }

    Component.onCompleted: if (page.bar) page.bar.scanBt()
    Component.onDestruction: if (page.bar) page.bar.stopBtScan()

    Card {
        PaneHeaderRow {
            wg: "bluetooth"
            c1: Theme.glyph.c1
            c2: Theme.glyph.c2
            title: I18n.tr("Bluetooth")
            description: I18n.tr("Connect to accessories you can use for activities such as streaming music, typing and gaming.")
                         + " <a href=\"https://wiki.archlinux.org/title/Bluetooth\">"
                         + I18n.tr("Learn more…") + "</a>"
            Toggle {
                large: true
                checked: page.bar ? page.bar.btOn : false
                onToggled: v => {
                    if (page.bar && page.bar.btOn !== v) {
                        page.bar.toggleBt();
                        if (v) page.bar.scanBt();
                    }
                }
            }
        }

        Item {
            width: parent.width
            height: noteLabel.implicitHeight + 22
            Rectangle {
                x: Theme.control.inset
                width: parent.width - 2 * Theme.control.inset
                height: 1
                color: Theme.colors.sep
            }
            Label {
                id: noteLabel
                x: Theme.control.inset
                y: 11
                leftPadding: 0
                width: parent.width - 2 * Theme.control.inset
                text: page.bar && page.bar.btOn
                      ? (page.hostName !== ""
                         ? I18n.tr("This computer is discoverable as \u201c") + page.hostName
                           + I18n.tr("\u201d while Bluetooth Settings is open.")
                         : I18n.tr("This computer is discoverable while Bluetooth Settings is open."))
                      : I18n.tr("Audio devices, keyboards, mice and game controllers use Bluetooth.")
            }
        }
    }

    Section {
        visible: page.bar && page.bar.btOn && page.myDevs.length > 0
        title: I18n.tr("My Devices")

        Repeater {
            model: page.myDevs
            delegate: Field {
                required property var modelData
                highlight: page.routeProps.focus === "bluetooth.devices"

                leading: WGlyph {
                    width: 20; height: 20
                    kind: modelData.icon || "bluetooth"
                    color: Theme.colors.text2
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                title: modelData.name
                subtitle: (page.bar && page.bar.btBusy === modelData.mac
                           ? (page.bar.btBusyAction === "forget" ? I18n.tr("Removing…")
                              : (page.bar.btBusyAction === "disconnect" ? I18n.tr("Disconnecting…")
                                 : I18n.tr("Connecting…")))
                           : (modelData.connected ? I18n.tr("Connected") : I18n.tr("Not Connected")))
                          + (modelData.bat !== "" ? " · " + modelData.bat + "%" : "")
                Row {
                    spacing: 10
                    Button {
                        text: modelData.connected ? I18n.tr("Disconnect") : I18n.tr("Connect")
                        enabled: !(page.bar && page.bar.btBusy !== "")
                        onClicked: if (page.bar) page.bar.connectBt(modelData.mac, modelData.connected)
                    }
                    InfoButton {
                        label: I18n.tr("Device details")
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: if (page.ctx) page.ctx.push("bt-device", {
                            mac: modelData.mac,
                            name: modelData.name,
                            icon: modelData.icon || "bluetooth"
                        })
                    }
                }
            }
        }
    }

    Section {
        visible: page.bar && page.bar.btOn
        title: I18n.tr("Nearby Devices")
        headerAccessory: Spinner {
            running: !!(page.bar && page.bar.btScanning)
            visible: running
            size: 15
        }

        Repeater {
            model: page.nearby
            delegate: Field {
                required property var modelData

                leading: WGlyph {
                    width: 20; height: 20
                    kind: modelData.icon || "bluetooth"
                    color: Theme.colors.text2
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                title: modelData.name
                subtitle: page.bar && page.bar.btBusy === modelData.mac
                          ? I18n.tr("Pairing…") : I18n.tr("Not paired")
                Button {
                    text: I18n.tr("Connect")
                    enabled: !(page.bar && page.bar.btBusy !== "")
                    onClicked: if (page.bar) page.bar.connectBt(modelData.mac, false)
                }
            }
        }

        Item {
            visible: page.nearby.length === 0 && page.bar && page.bar.btScanning
            width: parent.width
            height: 40
            Label {
                anchors.centerIn: parent
                width: implicitWidth
                leftPadding: 0
                text: I18n.tr("Searching…")
                font.pixelSize: Theme.type.body
            }
        }

        Field {
            highlight: page.routeProps.focus === "bluetooth.scan"
            visible: page.nearby.length === 0 && !(page.bar && page.bar.btScanning)
            title: I18n.tr("No new devices found")
            subtitle: I18n.tr("Put the device in pairing mode, then scan again.")
        }
    }

    Label {
        visible: page.bar && page.bar.btError !== ""
        text: page.bar ? page.bar.btError : ""
        secondary: false
    }
}
