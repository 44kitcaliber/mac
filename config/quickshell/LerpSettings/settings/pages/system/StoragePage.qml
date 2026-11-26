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
    title: I18n.tr("Storage")
    description: I18n.tr("Disk usage, categories and free space.")
    helpUrl: "https://wiki.archlinux.org/title/File_systems"
    footerRight: [
        Button {
            enabled: !page.loading
            text: I18n.tr("Refresh")
            onClicked: page.refresh()
        }
    ]

    readonly property string storageScript: Paths.asset("storage-info.sh")

    property bool loading: true
    property real totalBytes: 0
    property real usedBytes: 0
    property real availBytes: 0
    property string fsType: ""
    property string mountPoint: "/"
    property string devicePath: ""
    property var categories: []
    property var volumes: []

    readonly property real categorySum: {
        var s = 0;
        for (var i = 0; i < page.categories.length; i++) s += page.categories[i].bytes;
        return s;
    }
    readonly property real effectiveUsed: Math.max(page.usedBytes, page.categorySum)
    readonly property real effectiveTotal: Math.max(page.totalBytes, page.effectiveUsed + page.availBytes, 1)

    function colorForKey(key) {
        if (key === "apps") return Theme.colors.danger;
        if (key === "docs") return Theme.accent;
        if (key === "downloads") return Theme.colors.warn;
        if (key === "pictures") return Theme.colors.ok;
        if (key === "videos") return Qt.rgba(0.69, 0.32, 0.87, 1);
        if (key === "music") return Qt.rgba(1.0, 0.37, 0.50, 1);
        return Theme.colors.ctrlSel;
    }

    readonly property var barSegments: {
        var out = [];
        for (var i = 0; i < page.categories.length; i++) {
            var c = page.categories[i];
            if (c.bytes > 0) out.push({ label: I18n.tr(c.name), value: c.bytes, color: page.colorForKey(c.key) });
        }
        return out;
    }

    function fmtBytes(b) {
        var v = Number(b);
        if (!isFinite(v) || v <= 0) return I18n.tr("Zero KB");
        if (v >= 1e12) return (v / 1e12).toFixed(2) + " TB";
        if (v >= 1e9) return (v / 1e9).toFixed(v >= 100e9 ? 0 : 1) + " GB";
        if (v >= 1e6) return (v / 1e6).toFixed(v >= 100e6 ? 0 : 1) + " MB";
        if (v >= 1e3) return Math.round(v / 1e3) + " KB";
        return Math.round(v) + " B";
    }

    function refresh() {
        page.loading = true;
        storageProc.running = true;
    }

    function parseStorage(text) {
        var kv = Helpers.parseKeyValues(text, ["cat", "volume"]);
        if ("total" in kv) page.totalBytes = Number(kv.total) || 0;
        if ("used" in kv) page.usedBytes = Number(kv.used) || 0;
        if ("avail" in kv) page.availBytes = Number(kv.avail) || 0;
        if ("fs" in kv) page.fsType = kv.fs;
        if ("mount" in kv) page.mountPoint = kv.mount || "/";
        if ("dev" in kv) page.devicePath = kv.dev;
        page.categories = kv.cat.map(function(v) {
            var p = v.split("|");
            return { name: p[0] || "", bytes: Number(p[1]) || 0, key: p[2] || "system", path: p[3] || "" };
        });
        page.volumes = kv.volume.map(function(v) {
            var vp = v.split("|");
            return {
                mount: vp[0] || "",
                total: Number(vp[1]) || 0,
                used: Number(vp[2]) || 0,
                avail: Number(vp[3]) || 0,
                fs: vp[4] || ""
            };
        });
        page.loading = false;
    }

    Component.onCompleted: page.refresh()

    Process {
        id: storageProc
        command: ["sh", page.storageScript]
        stdout: StdioCollector { onStreamFinished: page.parseStorage(text) }
        onExited: (code, status) => { page.loading = false; }
    }

    Card {
        padding: 12
        spacing: 10

        Item {
            width: parent.width
            height: Math.max(volTitle.implicitHeight, volRight.implicitHeight)
            Label {
                id: volTitle
                secondary: false
                leftPadding: 0
                font.pixelSize: Theme.type.body
                font.weight: Font.DemiBold
                font.family: Theme.fontForWeight(Font.DemiBold)
                text: page.mountPoint === "/" ? I18n.tr("Internal Storage") : page.mountPoint
            }
            Row {
                id: volRight
                anchors.right: parent.right
                spacing: 8
                Spinner {
                    visible: page.loading
                    size: 14
                    running: page.loading
                    anchors.verticalCenter: parent.verticalCenter
                }
                Label {
                    width: implicitWidth
                    secondary: true
                    text: page.fmtBytes(page.effectiveUsed) + " " + I18n.tr("of") + " "
                          + page.fmtBytes(page.totalBytes) + " " + I18n.tr("used")
                    font.pixelSize: Theme.type.footnote
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }

        UsageBar {
            width: parent.width
            total: page.effectiveTotal
            segments: page.barSegments
            legend: true
            label: I18n.tr("Storage usage")
        }

        Label {
            leftPadding: 0
            text: page.fmtBytes(page.availBytes) + " " + I18n.tr("available")
                  + (page.fsType !== "" ? " \u00b7 " + page.fsType : "")
                  + (page.devicePath !== "" ? " \u00b7 " + page.devicePath : "")
        }
    }

    Card {
        Repeater {
            model: page.categories
            delegate: Field {
                required property var modelData
                title: I18n.tr(modelData.name)
                leading: Rectangle {
                    x: 5
                    width: 14; height: 14; radius: 4
                    color: page.colorForKey(modelData.key)
                }
                Row {
                    spacing: 8
                    Label {
                        width: implicitWidth
                        secondary: true
                        text: page.fmtBytes(modelData.bytes)
                        font.pixelSize: Theme.type.body
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    InfoButton {
                        visible: modelData.path !== "" && modelData.key !== "system"
                        label: I18n.tr("Open ") + I18n.tr(modelData.name)
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: Quickshell.execDetached(["xdg-open", modelData.path])
                    }
                }
            }
        }
        Field {
            title: I18n.tr("Available")
            leading: Rectangle {
                x: 5
                width: 14; height: 14; radius: 4
                color: Theme.colors.track
            }
            Label {
                width: implicitWidth
                secondary: true
                text: page.fmtBytes(page.availBytes)
                font.pixelSize: Theme.type.body
            }
        }
    }

    Section {
        visible: page.volumes.length > 0
        title: I18n.tr("Other Volumes")
        Repeater {
            model: page.volumes
            delegate: Field {
                required property var modelData
                title: modelData.mount
                subtitle: page.fmtBytes(modelData.avail) + " " + I18n.tr("available")
                          + (modelData.fs !== "" ? " \u00b7 " + modelData.fs : "")
                Label {
                    width: implicitWidth
                    secondary: true
                    text: page.fmtBytes(modelData.used) + " / " + page.fmtBytes(modelData.total)
                    font.pixelSize: Theme.type.body
                }
            }
        }
    }
}
