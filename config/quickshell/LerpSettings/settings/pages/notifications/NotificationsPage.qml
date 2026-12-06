import QtQuick
import UI
import Quickshell
import Quickshell.Io
import "../.."
import "../../PageHelpers.js" as Helpers
import LerpCore.I18n

PageBase {
    id: page
    title: I18n.tr("Notifications")
    description: I18n.tr("Banners, sounds and Notification Centre.")
    helpLabel: I18n.tr("Notifications Help")

    readonly property var bar: page.ctx ? page.ctx.bar : null
    readonly property bool dnd: page.bar ? page.bar.notifDnd === true : false
    readonly property bool uiSounds: page.bar ? page.bar.uiSounds !== false : true
    readonly property bool notificationsEnabled: {
        if (!page.ctx || !page.ctx.settings) return true;
        page.ctx.settings.generation;
        return page.ctx.settings.get("bar", "notificationsEnabled") !== false;
    }

    property var apps: []
    property bool appsLoaded: false
    property var selectedApp: null
    property string appActionError: ""

    readonly property string appScanScript:
        "perms=\"\"; "
        + "if command -v flatpak >/dev/null 2>&1; then "
        + "  perms=$(timeout 3 flatpak permissions notifications 2>/dev/null || true); "
        + "fi; "
        + Helpers.desktopScanCommand({ includeFlatpak: true, limit: 36 })
        + " | while IFS='\t' read -r _p id nm _ex ic fp; do "
        + "  st=\"default\"; "
        + "  if [ -n \"$fp\" ] && [ -n \"$perms\" ]; then "
        + "    p=$(printf '%s\\n' \"$perms\" | awk -F'\\t' -v a=\"$fp\" '$3==a{print $4; exit}'); "
        + "    case \"$p\" in *no*) st=\"off\" ;; *yes*) st=\"on\" ;; esac; "
        + "  fi; "
        + "  printf '%s\\t%s\\t%s\\t%s\\t%s\\n' \"$nm\" \"$id\" \"$ic\" \"$fp\" \"$st\"; "
        + "done"

    function parseApps(raw) {
        var lines = String(raw || "").split("\n");
        var out = [];
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i];
            if (!line) continue;
            var parts = line.split("\t");
            if (parts.length < 5) continue;
            out.push({
                name: parts[0],
                desktopId: parts[1],
                icon: parts[2],
                flatpakId: parts[3],
                portalState: parts[4]
            });
        }
        page.apps = out;
        page.appsLoaded = true;
    }

    function appSummary(app) {
        if (!app) return "";
        if (!page.notificationsEnabled) return I18n.tr("Off");
        if (app.portalState === "off") return I18n.tr("Off");
        return page.uiSounds ? I18n.tr("Banners, Sounds") : I18n.tr("Banners");
    }

    function openAppSheet(app) {
        page.selectedApp = app;
        page.appActionError = "";
        appSheet.open();
    }

    function setFlatpakNotif(app, allow) {
        if (!app || !app.flatpakId) return;
        page.appActionError = "";
        permSetProc.targetId = app.flatpakId;
        permSetProc.targetAllow = allow;
        permSetProc.command = ["flatpak", "permission-set", "notifications", "notification", app.flatpakId, allow ? "yes" : "no"];
        permSetProc.running = true;
    }

    Component.onCompleted: appScanProc.running = true

    Process {
        id: appScanProc
        command: ["sh", "-c", page.appScanScript]
        stdout: StdioCollector { onStreamFinished: page.parseApps(text) }
    }

    Process {
        id: permSetProc
        property string targetId: ""
        property bool targetAllow: true
        command: []
        stderr: StdioCollector {
            onStreamFinished: {
                var err = String(text || "").trim();
                if (err !== "") page.appActionError = err;
            }
        }
        onExited: code => {
            if (code !== 0 && page.appActionError === "") {
                page.appActionError = I18n.tr("Could not update notification permission.");
            } else if (code === 0 && page.selectedApp && page.selectedApp.flatpakId === permSetProc.targetId) {
                var updated = Object.assign({}, page.selectedApp, { portalState: permSetProc.targetAllow ? "on" : "off" });
                page.selectedApp = updated;
            }
            appScanProc.running = true;
        }
    }

    Card {
        PaneHeaderRow {
            wg: "bell"
            c1: page.route ? page.route.c1 : Theme.colors.danger
            c2: page.route ? page.route.c2 : Theme.colors.danger
            title: I18n.tr("Notifications")
            description: I18n.tr("Customise when and how notifications appear, if they play a sound and which apps can send them.")
        }
    }

    Section {
        title: I18n.tr("Notification Centre")
        subtitle: I18n.tr("Notification Centre shows your notifications in the top-right corner of your screen. You can show and hide Notification Centre by clicking the clock in the menu bar.")

        Field {
            title: I18n.tr("Allow notifications")
            subtitle: I18n.tr("Receive desktop notifications through Lerp's built-in notification daemon")
            Toggle {
                checked: page.notificationsEnabled
                onToggled: v => { if (page.ctx) page.ctx.setBar("notificationsEnabled", v); }
            }
        }
        Field {
            title: I18n.tr("Do Not Disturb")
            subtitle: page.dnd
                      ? I18n.tr("On — notification banners are silenced")
                      : I18n.tr("Off — notification banners are shown")
            chevron: true
            onClicked: if (page.ctx) page.ctx.push("focus")
            Label {
                width: implicitWidth
                text: page.dnd ? I18n.tr("On") : I18n.tr("Off")
                color: Theme.colors.text2
            }
        }
        Field {
            title: I18n.tr("Play interface sounds")
            subtitle: I18n.tr("Notifications, volume changes, screenshots and the lock screen")
            Toggle {
                checked: page.uiSounds
                onToggled: v => { if (page.ctx) page.ctx.setBar("uiSounds", v); }
            }
        }
        Field {
            title: I18n.tr("Screenshot notifications")
            Toggle {
                checked: page.bar ? page.bar.screenshotNotify !== false : true
                onToggled: v => { if (page.ctx) page.ctx.setBar("screenshotNotify", v); }
            }
        }
    }

    // Notification style sources (Mac/components/NotifBody.qml), like the Dock style sources:
    // Lerp keeps the original cards and × buttons; WacOS uses its Tahoe cards and a "Clear" pill.
    Section {
        title: I18n.tr("Appearance")

        Field {
            title: I18n.tr("Notification style")
            subtitle: I18n.tr("Sets the card layout and the Clear button together.")
            SPopUp {
                readonly property string cards: page.bar ? page.bar.notifCardStyle : "lerp"
                readonly property string clear: page.bar ? page.bar.notifClearStyle : "lerp"
                readonly property bool mixed: cards !== clear
                label: I18n.tr("Notification style")
                model: mixed ? [I18n.tr("Lerp"), I18n.tr("WacOS"), I18n.tr("Mixed")] : [I18n.tr("Lerp"), I18n.tr("WacOS")]
                current: mixed ? 2 : (cards === "wacos" ? 1 : 0)
                onActivated: i => {
                    if (!page.ctx || i > 1) return;
                    page.ctx.setBar("notifCardStyle", i === 1 ? "wacos" : "lerp");
                    page.ctx.setBar("notifClearStyle", i === 1 ? "wacos" : "lerp");
                }
            }
        }
        Field {
            title: I18n.tr("Cards")
            subtitle: I18n.tr("Lerp: large icon at the top, app name above the title. WacOS: smaller icon centred, title and time on one row.")
            SPopUp {
                label: I18n.tr("Cards")
                model: [I18n.tr("Lerp"), I18n.tr("WacOS")]
                current: page.bar && page.bar.notifCardStyle === "wacos" ? 1 : 0
                onActivated: i => { if (page.ctx) page.ctx.setBar("notifCardStyle", i === 1 ? "wacos" : "lerp"); }
            }
        }
        Field {
            title: I18n.tr("Clear button")
            subtitle: I18n.tr("Lerp: a title row and × buttons. WacOS: no title row and a Clear button under the list.")
            SPopUp {
                label: I18n.tr("Clear button")
                model: [I18n.tr("Lerp (×)"), I18n.tr("WacOS (Clear)")]
                current: page.bar && page.bar.notifClearStyle === "wacos" ? 1 : 0
                onActivated: i => { if (page.ctx) page.ctx.setBar("notifClearStyle", i === 1 ? "wacos" : "lerp"); }
            }
        }
        Repeater {
            model: [
                { id: "calendar", title: I18n.tr("Calendar widget"), subtitle: I18n.tr("Today's date in Notification Centre") },
                { id: "clock", title: I18n.tr("Clock widget"), subtitle: I18n.tr("An analog clock in Notification Centre") }
            ]
            delegate: Field {
                required property var modelData
                title: modelData.title
                subtitle: modelData.subtitle
                Toggle {
                    readonly property var list: page.bar && page.bar.notifWidgets ? page.bar.notifWidgets : []
                    checked: list.indexOf(modelData.id) >= 0
                    onToggled: v => {
                        if (!page.ctx) return;
                        var next = list.filter(w => w !== modelData.id);
                        if (v) next.push(modelData.id);
                        next.sort((a, b) => ["calendar", "clock"].indexOf(a) - ["calendar", "clock"].indexOf(b));
                        page.ctx.setBar("notifWidgets", next);
                    }
                }
            }
        }
    }

    Item {
        width: parent.width
        height: 26
        Row {
            anchors.right: parent.right
            spacing: 8
            Button {
                text: I18n.tr("Send Test Notification")
                onClicked: Quickshell.execDetached(["notify-send", "-a", I18n.tr("System Settings"), I18n.tr("Test notification"), I18n.tr("Notifications are working")])
            }
            Button {
                text: I18n.tr("Clear Notification Centre")
                onClicked: if (page.bar) page.bar.notifClearAnimated()
            }
        }
    }

    Section {
        title: I18n.tr("Application Notifications")

        Field {
            visible: page.appsLoaded && page.apps.length === 0
            title: I18n.tr("No desktop applications found")
            subtitle: I18n.tr("Installed applications with desktop entries appear here.")
        }
        Repeater {
            model: page.apps
            delegate: Field {
                required property var modelData
                title: modelData.name
                subtitle: page.appSummary(modelData)
                chevron: true
                onClicked: page.openAppSheet(modelData)
                leading: Item {
                    width: 24; height: 24
                    Icon {
                        id: appIc
                        anchors.fill: parent
                        name: modelData.icon
                        visible: resolved !== ""
                    }
                    Glyph {
                        anchors.fill: parent
                        visible: !appIc.visible
                        wg: "bell"
                        c1: Theme.colors.text2
                        c2: Theme.colors.text3
                    }
                }
            }
        }
    }

    Sheet {
        id: appSheet
        title: page.selectedApp ? page.selectedApp.name : ""
        primaryText: I18n.tr("Done")

        Card {
            Field {
                visible: !!(page.selectedApp && page.selectedApp.flatpakId !== "")
                title: I18n.tr("Allow notifications")
                subtitle: I18n.tr("Controlled through the Flatpak desktop portal")
                Toggle {
                    checked: page.selectedApp ? page.selectedApp.portalState !== "off" : true
                    onToggled: v => page.setFlatpakNotif(page.selectedApp, v)
                }
            }
            Field {
                visible: !(page.selectedApp && page.selectedApp.flatpakId !== "")
                title: I18n.tr("Notification style")
                subtitle: I18n.tr("Native desktop applications follow Notification Centre and Do Not Disturb settings.")
                Label {
                    width: implicitWidth
                    text: page.appSummary(page.selectedApp)
                    color: Theme.colors.text2
                }
            }
            Field {
                title: I18n.tr("Sound for notifications")
                subtitle: I18n.tr("Controlled by Play interface sounds")
                Label {
                    width: implicitWidth
                    text: page.uiSounds ? I18n.tr("On") : I18n.tr("Off")
                    color: Theme.colors.text2
                }
            }
            Field {
                title: I18n.tr("Test notification")
                Button {
                    text: I18n.tr("Send Test")
                    onClicked: {
                        if (!page.selectedApp) return;
                        Quickshell.execDetached(["notify-send", "-a", page.selectedApp.name, page.selectedApp.name, I18n.tr("Sample notification")]);
                    }
                }
            }
        }

        Label {
            visible: page.appActionError !== ""
            width: parent.width
            text: page.appActionError
            color: Theme.colors.danger
        }
    }
}
