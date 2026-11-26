import QtQuick
import UI
import Quickshell.Io
import "../.."
import "../../PageHelpers.js" as Helpers
import LerpCore.I18n

PageBase {
    id: page
    title: I18n.tr("Date & Time")
    description: I18n.tr("Time zone, network time and clock format.")
    helpUrl: "https://wiki.archlinux.org/title/System_time"

    property bool systemdOk: false
    property bool ntpEnabled: false
    property bool ntpSynced: false
    property string timezone: ""
    property var timezones: []
    property string tzSearch: ""
    property string selectedTz: ""
    property string statusError: ""
    property string formattedNow: ""

    readonly property bool use24h: page.ctx && page.ctx.bar ? page.ctx.bar.use24h !== false : true
    readonly property bool showSeconds: page.ctx && page.ctx.bar ? page.ctx.bar.showSeconds === true : false

    readonly property var filteredZones: {
        var q = page.tzSearch.trim().toLowerCase();
        var out = [];
        for (var i = 0; i < page.timezones.length; i++) {
            var z = page.timezones[i];
            if (q === "" || z.toLowerCase().indexOf(q) >= 0) {
                out.push(z);
                if (out.length >= 60) break;
            }
        }
        return out;
    }

    function updateClock() {
        page.formattedNow = Helpers.formatDateTime(new Date(), page.use24h, page.showSeconds);
    }

    function setNtp(on) {
        if (!page.systemdOk) return;
        page.statusError = "";
        ntpProc.wanted = on;
        ntpProc.command = ["pkexec", "timedatectl", "set-ntp", on ? "true" : "false"];
        ntpProc.running = true;
    }

    function applyTimezone(tz) {
        if (!page.systemdOk || tz === "" || tz === page.timezone) return;
        page.statusError = "";
        tzSetProc.wanted = tz;
        tzSetProc.command = ["pkexec", "timedatectl", "set-timezone", tz];
        tzSetProc.running = true;
    }

    Component.onCompleted: {
        page.updateClock();
        tdQuery.running = true;
        tzListProc.running = true;
    }

    onUse24hChanged: page.updateClock()
    onShowSecondsChanged: page.updateClock()

    Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: page.updateClock()
    }

    Process {
        id: tdQuery
        command: ["sh", "-c",
            "if timedatectl show -p Timezone -p NTP -p NTPSynchronized 2>/dev/null; then echo systemd_ok=1; "
            + "else echo systemd_ok=0; "
            + "tz=$(readlink /etc/localtime 2>/dev/null | sed 's|.*/zoneinfo/||'); "
            + "[ -n \"$tz\" ] || tz=$(cat /etc/timezone 2>/dev/null | tr -d '\\n'); "
            + "echo Timezone=$tz; fi"]
        stdout: StdioCollector {
            onStreamFinished: {
                var kv = Helpers.parseKeyValues(text);
                if ("systemd_ok" in kv) page.systemdOk = kv.systemd_ok === "1";
                if (kv.Timezone) page.timezone = kv.Timezone;
                if ("NTP" in kv) page.ntpEnabled = kv.NTP === "yes";
                if ("NTPSynchronized" in kv) page.ntpSynced = kv.NTPSynchronized === "yes";
            }
        }
    }

    Process {
        id: tzListProc
        command: ["sh", "-c",
            "timedatectl list-timezones 2>/dev/null "
            + "|| awk '!/^#/ && NF>=3 { print $3 }' /usr/share/zoneinfo/zone1970.tab 2>/dev/null | sort -u"]
        stdout: StdioCollector {
            onStreamFinished: {
                var raw = String(text || "").trim().split("\n");
                var out = [];
                for (var i = 0; i < raw.length; i++) {
                    var z = raw[i].trim();
                    if (z !== "") out.push(z);
                }
                page.timezones = out;
            }
        }
    }

    Process {
        id: ntpProc
        property bool wanted: false
        command: []
        stderr: StdioCollector { onStreamFinished: if (String(text || "").trim() !== "") page.statusError = String(text || "").trim() }
        onExited: (code, status) => {
            if (code === 0) { page.ntpEnabled = ntpProc.wanted; page.statusError = ""; }
            else if (page.statusError === "") page.statusError = I18n.tr("Could not change network time synchronisation.");
        }
    }

    Process {
        id: tzSetProc
        property string wanted: ""
        command: []
        stderr: StdioCollector { onStreamFinished: if (String(text || "").trim() !== "") page.statusError = String(text || "").trim() }
        onExited: (code, status) => {
            if (code === 0) { page.timezone = tzSetProc.wanted; page.statusError = ""; page.updateClock(); }
            else if (page.statusError === "") page.statusError = I18n.tr("Could not change the time zone.");
        }
    }

    Card {
        Field {
            title: I18n.tr("Set time and date automatically")
            subtitle: page.statusError !== "" ? page.statusError
                      : (!page.systemdOk ? I18n.tr("timedatectl is unavailable in this session.")
                      : (page.ntpSynced ? I18n.tr("Synchronised via NTP") : I18n.tr("Use network time servers (systemd-timesyncd)")))
            enabled: page.systemdOk
            Toggle {
                checked: page.ntpEnabled
                onToggled: v => page.setNtp(v)
            }
        }
        Field {
            title: I18n.tr("Date and time")
            Label {
                width: implicitWidth
                secondary: true
                text: page.formattedNow
                font.pixelSize: Theme.type.body
            }
        }
    }

    Card {
        Field {
            title: I18n.tr("Time zone")
            subtitle: !page.systemdOk && page.timezone !== "" ? I18n.tr("Read from /etc/localtime") : ""
            Row {
                spacing: 8
                Label {
                    width: implicitWidth
                    secondary: true
                    text: page.timezone !== "" ? page.timezone : I18n.tr("Unknown")
                    font.pixelSize: Theme.type.body
                    anchors.verticalCenter: parent.verticalCenter
                }
                Button {
                    enabled: page.systemdOk && page.timezones.length > 0
                    text: I18n.tr("Change\u2026")
                    onClicked: {
                        page.tzSearch = "";
                        page.selectedTz = page.timezone;
                        tzSheet.open();
                    }
                }
            }
        }
    }

    Card {
        Field {
            title: I18n.tr("24-hour time")
            Toggle {
                checked: page.use24h
                onToggled: v => { if (page.ctx) page.ctx.setBar("use24h", v); }
            }
        }
        Field {
            title: I18n.tr("Show seconds")
            subtitle: I18n.tr("Display seconds in the menu bar clock")
            Toggle {
                checked: page.showSeconds
                onToggled: v => { if (page.ctx) page.ctx.setBar("showSeconds", v); }
            }
        }
        Field {
            title: I18n.tr("Show date")
            subtitle: I18n.tr("Display the date beside the clock in the menu bar")
            Toggle {
                checked: page.ctx && page.ctx.bar ? page.ctx.bar.showDate !== false : true
                onToggled: v => { if (page.ctx) page.ctx.setBar("showDate", v); }
            }
        }
    }

    Sheet {
        id: tzSheet
        title: I18n.tr("Time Zone")
        primaryText: I18n.tr("Set")
        secondaryText: I18n.tr("Cancel")
        primaryEnabled: page.selectedTz !== "" && page.selectedTz !== page.timezone
        onAccepted: page.applyTimezone(page.selectedTz)

        SearchField {
            width: parent.width
            placeholder: I18n.tr("Search cities or regions")
            text: page.tzSearch
            onTextChanged: page.tzSearch = text
        }

        Card {
            Repeater {
                model: page.filteredZones
                delegate: Field {
                    required property string modelData
                    title: modelData
                    clickable: true
                    highlight: modelData === page.selectedTz
                    onClicked: page.selectedTz = modelData
                    Label {
                        visible: modelData === page.selectedTz
                        width: implicitWidth
                        secondary: false
                        text: "\u2713"
                        font.pixelSize: Theme.type.body
                    }
                }
            }
            StatusRow {
                visible: page.filteredZones.length === 0
                title: I18n.tr("No matching time zones")
            }
        }
    }
}
