import QtQuick
import UI
import Quickshell.Io
import "../.."
import "../../PageHelpers.js" as Helpers
import LerpCore
import LerpCore.I18n

PageBase {
    id: page
    title: I18n.tr("Software Update")
    description: I18n.tr("Keep the system and Lerp up to date.")
    helpUrl: "https://wiki.archlinux.org/title/System_maintenance"

    readonly property string updateScript: Paths.asset("update-info.sh")

    property bool checking: true
    property string osName: "Linux"
    property string kernel: ""
    property string pkgMgr: "none"
    property int pkgCount: 0
    property var pkgItems: []
    property int flatpakCount: 0
    property var flatpakItems: []
    property string desktopStatus: ""
    property bool desktopChecking: false
    property bool systemdOk: false
    property string autoUnit: ""
    property bool autoEnabled: false
    property string autoError: ""
    property string lastChecked: ""

    readonly property int totalUpdates: page.pkgCount + page.flatpakCount
    readonly property string updateHeadline: {
        if (page.totalUpdates === 1) return I18n.tr("1 Update Available");
        return page.totalUpdates + I18n.tr(" Updates Available");
    }
    readonly property string updateSummary: {
        var parts = [];
        if (page.pkgCount > 0) parts.push(page.pkgCount + (page.pkgCount === 1 ? I18n.tr(" system package") : I18n.tr(" system packages")));
        if (page.flatpakCount > 0) parts.push(page.flatpakCount + (page.flatpakCount === 1 ? I18n.tr(" Flatpak app") : I18n.tr(" Flatpak apps")));
        return parts.join(" \u00b7 ");
    }

    function checkNow() {
        page.checking = true;
        updateCheck.running = true;
    }

    function checkDesktop() {
        page.desktopChecking = true;
        page.desktopStatus = I18n.tr("Checking\u2026");
        desktopCheckProc.running = true;
    }

    function runSystemUpdate() {
        var cmds = [];
        if (page.pkgCount > 0) {
            if (page.pkgMgr === "pacman")
                cmds.push("if command -v paru >/dev/null 2>&1; then paru -Syu; elif command -v yay >/dev/null 2>&1; then yay -Syu; else sudo pacman -Syu; fi");
            else if (page.pkgMgr === "dnf")
                cmds.push("sudo dnf upgrade");
            else if (page.pkgMgr === "apt")
                cmds.push("sudo apt-get update && sudo apt-get upgrade");
            else if (page.pkgMgr === "zypper")
                cmds.push("sudo zypper dup");
        }
        if (page.flatpakCount > 0) cmds.push("flatpak update");
        if (cmds.length === 0 || !page.ctx) return;
        page.ctx.openTerminal(cmds.join(" && "));
    }

    function runDesktopUpdate() {
        if (!page.ctx) return;
        var helper = Paths.bin("lerp-update");
        page.ctx.openTerminal("if command -v lerp-update >/dev/null 2>&1; then lerp-update; else \"" + helper + "\"; fi");
    }

    function toggleAutoTimer(on) {
        if (!page.systemdOk || page.autoUnit === "") return;
        page.autoError = "";
        autoSet.wanted = on;
        autoSet.command = ["pkexec", "systemctl", on ? "enable" : "disable", "--now", page.autoUnit];
        autoSet.running = true;
    }

    function parseUpdateInfo(text) {
        var kv = Helpers.parseKeyValues(text, ["pkg_item", "flatpak_item"]);
        if (kv.os) page.osName = kv.os;
        if ("kernel" in kv) page.kernel = kv.kernel;
        if ("pkg_mgr" in kv) page.pkgMgr = kv.pkg_mgr;
        if ("pkg_count" in kv) page.pkgCount = Number(kv.pkg_count) || 0;
        if ("flatpak_count" in kv) page.flatpakCount = Number(kv.flatpak_count) || 0;
        if ("lerp_status" in kv) page.desktopStatus = kv.lerp_status;
        if ("systemd_ok" in kv) page.systemdOk = kv.systemd_ok === "1";
        if ("auto_unit" in kv) page.autoUnit = kv.auto_unit;
        if ("auto_enabled" in kv) page.autoEnabled = kv.auto_enabled === "1";
        page.pkgItems = kv.pkg_item.map(function(v) {
            var p = v.split("|");
            return { name: p[0] || "", detail: p[1] || "" };
        });
        page.flatpakItems = kv.flatpak_item.map(function(v) {
            var p = v.split("|");
            return { name: p[0] || "", detail: p[1] || "" };
        });
        page.lastChecked = I18n.tr("Last checked today at ") + Helpers.formatTime(new Date(), true, false);
        page.checking = false;
    }

    Component.onCompleted: page.checkNow()

    Process {
        id: updateCheck
        command: ["sh", page.updateScript]
        stdout: StdioCollector { onStreamFinished: page.parseUpdateInfo(text) }
        onExited: (code, status) => { if (page.checking) page.checking = false; }
    }

    Process {
        id: desktopCheckProc
        command: ["sh", "-c", "timeout 30 lerp-update --check 2>&1 || { [ $? -ne 124 ] || echo 'error: timed out'; }"]
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = String(text || "").trim().split("\n"), reason = "";
                for (var i = 0; i < lines.length; i++)
                    if (lines[i].indexOf("warning:") === 0 || lines[i].indexOf("error:") === 0) reason = lines[i];
                if (reason === "error: timed out") reason = I18n.tr("The update check timed out.");
                page.desktopStatus = reason || (lines.length ? lines[lines.length - 1] : "");
                page.desktopChecking = false;
            }
        }
        onExited: (code, status) => { page.desktopChecking = false; }
    }

    Process {
        id: autoSet
        property bool wanted: false
        command: []
        stderr: StdioCollector { onStreamFinished: if (String(text || "").trim() !== "") page.autoError = String(text || "").trim() }
        onExited: (code, status) => {
            if (code === 0) {
                page.autoEnabled = autoSet.wanted;
                page.autoError = "";
            } else if (page.autoError === "") {
                page.autoError = I18n.tr("Could not change the automatic update timer.");
            }
        }
    }

    Card {
        Field {
            visible: page.checking
            title: I18n.tr("Checking for updates\u2026")
            Spinner {
                size: 16
                running: page.checking
            }
        }
        Field {
            visible: !page.checking && page.totalUpdates > 0
            title: page.updateHeadline
            subtitle: page.updateSummary
            leading: Glyph {
                width: 26; height: 26; radius: 7
                wg: "update"
                c1: Theme.colors.ctrlSel; c2: Theme.colors.surfaceHigh
            }
            Row {
                spacing: 8
                Button {
                    text: I18n.tr("Update Now")
                    onClicked: page.runSystemUpdate()
                }
                InfoButton {
                    label: I18n.tr("Update details")
                    anchors.verticalCenter: parent.verticalCenter
                    onClicked: detailsSheet.open()
                }
            }
        }
        Field {
            visible: !page.checking && page.totalUpdates === 0
            title: I18n.tr("Your system is up to date")
            subtitle: page.lastChecked !== "" ? page.lastChecked : ""
            Button {
                text: I18n.tr("Check Again")
                onClicked: page.checkNow()
            }
        }
    }

    Card {
        Field {
            title: I18n.tr("Installed")
            Label {
                width: implicitWidth
                secondary: true
                text: page.osName + (page.kernel !== "" ? " \u00b7 " + page.kernel : "")
                font.pixelSize: Theme.type.body
            }
        }
    }

    Card {
        Field {
            title: I18n.tr("Automatic Updates")
            subtitle: page.autoUnit !== "" ? page.autoUnit : ""
            Row {
                spacing: 8
                Label {
                    width: implicitWidth
                    secondary: true
                    text: page.autoEnabled ? I18n.tr("On") : I18n.tr("Off")
                    font.pixelSize: Theme.type.body
                    anchors.verticalCenter: parent.verticalCenter
                }
                InfoButton {
                    label: I18n.tr("Automatic Updates options")
                    anchors.verticalCenter: parent.verticalCenter
                    onClicked: autoSheet.open()
                }
            }
        }
    }

    Section {
        title: I18n.tr("Lerp Checkout")
        Field {
            title: I18n.tr("Lerp")
            subtitle: page.desktopStatus !== "" ? page.desktopStatus
                      : I18n.tr("Updates come from this git checkout, not a release server.")
            Row {
                spacing: 8
                Button {
                    enabled: !page.desktopChecking
                    text: I18n.tr("Check")
                    onClicked: page.checkDesktop()
                }
                Button {
                    text: I18n.tr("Update Now")
                    onClicked: page.runDesktopUpdate()
                }
            }
        }
    }

    Label {
        width: parent.width
        topPadding: 8
        horizontalAlignment: Text.AlignHCenter
        text: I18n.tr("System updates run in your terminal using your distribution's package manager.")
        font.pixelSize: Theme.type.footnote
    }

    Sheet {
        id: detailsSheet
        title: page.updateHeadline
        primaryText: I18n.tr("Update Now")
        secondaryText: I18n.tr("Done")
        onAccepted: page.runSystemUpdate()

        Card {
            visible: page.pkgItems.length > 0
            Repeater {
                model: page.pkgItems
                delegate: Field {
                    required property var modelData
                    title: modelData.name
                    Label {
                        width: implicitWidth
                        secondary: true
                        text: modelData.detail
                        font.pixelSize: Theme.type.footnote
                    }
                }
            }
        }

        Section {
            visible: page.flatpakItems.length > 0
            title: I18n.tr("Flatpak")
            Repeater {
                model: page.flatpakItems
                delegate: Field {
                    required property var modelData
                    title: modelData.name
                    Label {
                        width: implicitWidth
                        secondary: true
                        text: modelData.detail
                        font.pixelSize: Theme.type.footnote
                    }
                }
            }
        }
    }

    Sheet {
        id: autoSheet
        title: I18n.tr("Automatically")
        primaryText: I18n.tr("Done")

        Card {
            Field {
                visible: page.systemdOk && page.autoUnit !== ""
                title: I18n.tr("Check for updates in the background")
                subtitle: page.autoError !== "" ? page.autoError : page.autoUnit
                Toggle {
                    checked: page.autoEnabled
                    onToggled: v => page.toggleAutoTimer(v)
                }
            }
            Field {
                visible: !page.systemdOk || page.autoUnit === ""
                title: I18n.tr("Background update timer")
                subtitle: !page.systemdOk
                          ? I18n.tr("systemd is not reachable in this session.")
                          : I18n.tr("No automatic update systemd timer is installed on this system.")
            }
        }
    }
}
