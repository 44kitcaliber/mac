import QtQuick
import UI
import Quickshell
import Quickshell.Io
import "../.."
import "../../PageHelpers.js" as Helpers
import LerpCore
import LerpCore.I18n

PageBase {
    id: page
    title: I18n.tr("About")
    description: I18n.tr("Name, hardware, software versions and Lerp credits.")
    helpUrl: page.homeUrl

    readonly property string infoScript: Paths.asset("about-info.sh")

    property string model: ""
    property string sub: ""
    property string deviceKind: "desktop"
    property string hostname: ""
    property string serial: ""
    property string cpu: ""
    property string cpusub: ""
    property string gpu: ""
    property string mem: ""
    property string disk: ""
    property string disksub: ""
    property string kernel: ""
    property string hyprland: ""
    property string quickshell: ""
    property string osname: "Linux"
    property string osver: ""
    property string pretty: "Linux"
    property string homeUrl: "https://www.kernel.org"

    function parseInfo(text) {
        var kv = Helpers.parseKeyValues(text);
        if ("model" in kv) page.model = kv.model;
        if ("sub" in kv) page.sub = kv.sub;
        if (kv.kind) page.deviceKind = kv.kind;
        if ("hostname" in kv) page.hostname = kv.hostname;
        if ("serial" in kv) page.serial = kv.serial;
        if ("cpu" in kv) page.cpu = kv.cpu;
        if ("cpusub" in kv) page.cpusub = kv.cpusub;
        if ("gpu" in kv) page.gpu = kv.gpu;
        if ("mem" in kv) page.mem = kv.mem;
        if ("disk" in kv) page.disk = kv.disk;
        if ("disksub" in kv) page.disksub = kv.disksub;
        if ("kernel" in kv) page.kernel = kv.kernel;
        if ("hyprland" in kv) page.hyprland = kv.hyprland;
        if ("quickshell" in kv) page.quickshell = kv.quickshell;
        if (kv.osname) page.osname = kv.osname;
        if ("osver" in kv) page.osver = kv.osver;
        if (kv.pretty) page.pretty = kv.pretty;
        if (kv.home) page.homeUrl = kv.home;
    }

    Component.onCompleted: aboutInfo.running = true

    Process {
        id: aboutInfo
        command: ["sh", page.infoScript]
        stdout: StdioCollector { onStreamFinished: page.parseInfo(text) }
    }

    Column {
        width: parent.width
        topPadding: 10
        bottomPadding: 12
        spacing: 6

        DevicePicture {
            anchors.horizontalCenter: parent.horizontalCenter
            kind: page.deviceKind
        }
        Label {
            width: parent.width
            title: true
            topPadding: 6
            leftPadding: 0
            horizontalAlignment: Text.AlignHCenter
            text: page.model !== "" ? page.model : (page.hostname !== "" ? page.hostname : I18n.tr("Linux Computer"))
            font.pixelSize: 22
            font.family: Theme.fontForWeight(Font.Bold)
            font.weight: Font.Bold
        }
        Label {
            visible: page.sub !== ""
            width: parent.width
            leftPadding: 0
            horizontalAlignment: Text.AlignHCenter
            text: page.sub
            font.pixelSize: Theme.type.footnote
        }
    }

    Card {
        Field {
            title: I18n.tr("Name")
            Label {
                width: implicitWidth
                secondary: false
                text: page.hostname !== "" ? page.hostname : "\u2014"
                font.pixelSize: Theme.type.body
            }
        }
        Field {
            title: I18n.tr("Chip")
            subtitle: page.cpusub
            Label {
                width: implicitWidth
                secondary: true
                text: page.cpu !== "" ? page.cpu : "\u2014"
                font.pixelSize: Theme.type.body
            }
        }
        Field {
            visible: page.gpu !== ""
            title: I18n.tr("Graphics")
            Label {
                width: implicitWidth
                secondary: true
                text: page.gpu.replace(/\|/g, ", ")
                font.pixelSize: Theme.type.body
            }
        }
        Field {
            title: I18n.tr("Memory")
            Label {
                width: implicitWidth
                secondary: true
                text: page.mem !== "" ? page.mem : "\u2014"
                font.pixelSize: Theme.type.body
            }
        }
        Field {
            visible: page.serial !== ""
            title: I18n.tr("Serial number")
            Label {
                width: implicitWidth
                secondary: true
                text: page.serial
                font.pixelSize: Theme.type.body
            }
        }
    }

    Section {
        title: page.osname
        Field {
            title: page.pretty
            subtitle: page.kernel !== "" ? I18n.tr("Kernel ") + page.kernel : ""
            leading: Glyph {
                width: 24; height: 24; radius: 6
                wg: "laptop"
                c1: Theme.colors.ctrlSel; c2: Theme.colors.surfaceHigh
            }
            Label {
                width: implicitWidth
                secondary: true
                text: page.osver !== "" ? (/^[0-9]/.test(page.osver) ? I18n.tr("Version ") + page.osver : page.osver) : ""
                font.pixelSize: Theme.type.body
            }
        }
        Field {
            title: "Lerp"
            subtitle: (page.hyprland !== "" ? "Hyprland " + page.hyprland : "Hyprland")
                      + " \u00b7 "
                      + (page.quickshell !== "" ? "Quickshell " + page.quickshell : "Quickshell")
            leading: Image {
                width: 24; height: 24
                source: Qt.resolvedUrl("../../../assets/lerp-logo.svg")
                sourceSize.width: 48; sourceSize.height: 48
                fillMode: Image.PreserveAspectFit
                smooth: true; mipmap: true
            }
            Label {
                width: implicitWidth
                secondary: true
                text: I18n.tr("Version ") + (page.ctx ? page.ctx.version : "")
                font.pixelSize: Theme.type.body
            }
        }
    }

    Section {
        title: I18n.tr("Storage")
        Field {
            title: page.disk !== "" ? page.disk : I18n.tr("Internal Storage")
            subtitle: page.disksub
            Button {
                text: I18n.tr("Storage Settings\u2026")
                onClicked: if (page.ctx) page.ctx.push("storage")
            }
        }
    }

    Section {
        title: I18n.tr("Configuration")
        Field {
            title: I18n.tr("Configuration Folder")
            subtitle: page.ctx ? page.ctx.configDir : ""
            Button {
                text: I18n.tr("Open")
                onClicked: if (page.ctx) Quickshell.execDetached(["xdg-open", page.ctx.configDir])
            }
        }
        Field {
            title: I18n.tr("Configuration Health")
            subtitle: I18n.tr("Validation, quarantine and migration notes")
            chevron: true
            onClicked: if (page.ctx) page.ctx.push("diagnostics")
        }
        Field {
            title: I18n.tr("Install Dependencies")
            subtitle: I18n.tr("On Arch Linux, installs the curated Quickshell, wallpaper, capture, font and icon package list with pacman/paru in a terminal.")
            Button {
                text: I18n.tr("Install\u2026")
                onClicked: if (page.ctx) page.ctx.openTerminal('"' + Paths.bin("lerp-bootstrap") + '" --packages')
            }
        }
    }
}
