import QtQuick
import UI
import Quickshell.Io
import "../.."
import "../../PageHelpers.js" as Helpers
import LerpCore
import LerpCore.I18n

PageBase {
    id: page
    title: I18n.tr("Firewall")
    description: I18n.tr("Incoming connections and the system firewall.")
    helpUrl: "https://wiki.archlinux.org/title/Firewalls"
    footerRight: [
        Button {
            text: I18n.tr("Options…")
            enabled: page.loaded && page.backend !== "none" && page.active && !page.busy
            onClicked: page.openOptions()
        }
    ]

    readonly property string fwScript: Paths.asset("firewall-ctl.sh")

    property string backend: "none"
    property bool active: false
    property bool blockAll: true
    property bool stealth: false
    property bool logging: false
    property string zone: ""
    property bool loaded: false
    property bool busy: false
    property string actionError: ""

    property bool optBlockAll: true
    property bool optStealth: false
    property bool optLogging: false

    readonly property string backendLabel: page.backend === "ufw" ? "UFW"
        : (page.backend === "firewalld" ? "firewalld" : "")

    function refresh() {
        if (!statusProc.running) statusProc.running = true;
    }
    function setFirewallEnabled(on) {
        if (page.backend === "none" || page.busy || on === page.active) return;
        page.actionError = "";
        page.busy = true;
        opProc.command = ["sh", page.fwScript, "set-enabled", page.backend, on ? "1" : "0"];
        opProc.running = true;
    }
    function openOptions() {
        page.optBlockAll = page.blockAll;
        page.optStealth = page.stealth;
        page.optLogging = page.logging;
        optionsSheet.open();
    }
    function applyOptions() {
        if (page.backend === "none" || page.busy) return;
        if (page.optBlockAll === page.blockAll
                && page.optStealth === page.stealth
                && page.optLogging === page.logging) return;
        page.actionError = "";
        page.busy = true;
        opProc.command = [
            "sh", page.fwScript, "set-options", page.backend,
            page.optBlockAll ? "1" : "0",
            page.optStealth ? "1" : "0",
            page.optLogging ? "1" : "0"
        ];
        opProc.running = true;
    }

    Component.onCompleted: refresh()

    Process {
        id: statusProc
        command: ["sh", page.fwScript, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                var kv = Helpers.parseKeyValues(text);
                if ("backend" in kv) page.backend = kv.backend;
                if ("active" in kv) page.active = kv.active === "1";
                if ("block_all" in kv) page.blockAll = kv.block_all === "1";
                if ("stealth" in kv) page.stealth = kv.stealth === "1";
                if ("logging" in kv) page.logging = kv.logging !== "" && kv.logging !== "off";
                if ("zone" in kv) page.zone = kv.zone;
                page.loaded = true;
            }
        }
    }

    Process {
        id: opProc
        stderr: StdioCollector { id: opErr }
        onExited: code => {
            page.busy = false;
            if (code !== 0) {
                var detail = String(opErr.text || "").replace(/\s+/g, " ").trim();
                // Exit 126 is polkit prompt dismissal.
                if (code === 126 || detail.indexOf("dismissed") >= 0)
                    page.actionError = I18n.tr("Authentication was cancelled.");
                else
                    page.actionError = detail !== "" ? detail : I18n.tr("Could not update firewall settings.");
            }
            page.refresh();
        }
    }

    Card {
        PaneHeaderRow {
            wg: "shield"
            c1: Qt.rgba(1.0, 0.62, 0.04, 1)
            c2: Qt.rgba(0.92, 0.44, 0.0, 1)
            title: I18n.tr("Firewall")
            description: !page.loaded
                         ? I18n.tr("Checking firewall status…")
                         : (page.backend === "none"
                            ? I18n.tr("No supported firewall (ufw or firewalld) is installed. Install ufw or firewalld to filter incoming connections.")
                            : (page.active
                               ? I18n.tr("This computer\u2019s firewall is turned on and actively filtering incoming connections.")
                                 + (page.backendLabel !== "" ? " (" + page.backendLabel
                                    + (page.zone !== "" ? " · " + page.zone : "") + ")" : "")
                               : I18n.tr("This computer\u2019s firewall is currently turned off. All incoming connections to this computer are allowed.")))
            Toggle {
                large: true
                enabled: page.loaded && page.backend !== "none" && !page.busy
                checked: page.active
                onToggled: v => page.setFirewallEnabled(v)
            }
        }
    }

    Label {
        visible: page.actionError !== ""
        text: page.actionError
        secondary: false
    }

    Sheet {
        id: optionsSheet
        title: I18n.tr("Firewall Options")
        primaryText: I18n.tr("OK")
        secondaryText: I18n.tr("Cancel")
        onAccepted: page.applyOptions()

        Card {
            Field {
                title: I18n.tr("Block all incoming connections")
                subtitle: I18n.tr("Deny unsolicited incoming network connections by default.")
                Toggle {
                    checked: page.optBlockAll
                    onToggled: v => { page.optBlockAll = v; }
                }
            }
            Field {
                title: I18n.tr("Enable stealth mode")
                subtitle: I18n.tr("Don\u2019t respond to or acknowledge attempts to access this computer from the network using ICMP, such as Ping.")
                Toggle {
                    checked: page.optStealth
                    onToggled: v => { page.optStealth = v; }
                }
            }
            Field {
                title: I18n.tr("Enable firewall logging")
                subtitle: I18n.tr("Record blocked incoming connections in the system log.")
                Toggle {
                    checked: page.optLogging
                    onToggled: v => { page.optLogging = v; }
                }
            }
        }
    }
}
