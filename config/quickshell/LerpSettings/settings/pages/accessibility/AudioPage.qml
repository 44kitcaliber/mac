import QtQuick
import UI
import Quickshell.Io
import "../.."
import "../../PageHelpers.js" as Helpers
import LerpCore
import LerpCore.I18n

PageBase {
    id: page
    title: I18n.tr("Audio")
    description: I18n.tr("Mono audio and visual alerts.")
    helpLabel: I18n.tr("Audio accessibility help")
    helpUrl: "https://wiki.archlinux.org/title/PipeWire"

    readonly property string audioHelper: Paths.asset("a11y-audio.sh")

    property bool statusChecked: false
    property bool audioAvailable: false
    property bool monoActive: false
    property bool audioBusy: false
    property string audioError: ""
    property bool gsettingsAvailable: false
    property bool visualBell: false

    function parseStatus(raw) {
        var kv = Helpers.parseKeyValues(raw);
        if ("audio" in kv) page.audioAvailable = kv.audio === "1";
        if ("mono" in kv) page.monoActive = kv.mono === "1";
        if ("gsettings" in kv) page.gsettingsAvailable = kv.gsettings === "1";
        if ("visual_bell" in kv) page.visualBell = kv.visual_bell === "1";
        page.statusChecked = true;
    }

    function setMono(on) {
        if (!page.audioAvailable || page.audioBusy) return;
        page.audioError = "";
        page.audioBusy = true;
        monoProc.wanted = on;
        monoProc.command = ["sh", page.audioHelper, "mono", on ? "1" : "0"];
        monoProc.running = true;
    }

    function setFlash(on) {
        page.visualBell = on;
        flashProc.command = ["sh", page.audioHelper, "flash", on ? "1" : "0"];
        flashProc.running = true;
    }

    Component.onCompleted: statusProc.running = true

    Process {
        id: statusProc
        command: ["sh", page.audioHelper, "status"]
        stdout: StdioCollector { onStreamFinished: page.parseStatus(text) }
        onExited: page.statusChecked = true
    }

    Process {
        id: monoProc
        property bool wanted: false
        command: []
        stderr: StdioCollector {
            onStreamFinished: {
                var err = String(text || "").trim();
                if (err !== "") page.audioError = err;
            }
        }
        onExited: code => {
            page.audioBusy = false;
            if (code === 0) page.monoActive = monoProc.wanted;
            else statusProc.running = true;
        }
    }

    Process { id: flashProc; command: [] }

    Card {
        Field {
            title: I18n.tr("Flash the screen when an alert sound occurs")
            subtitle: page.gsettingsAvailable || !page.statusChecked
                      ? I18n.tr("Uses visual bell for supported apps and terminals.")
                      : I18n.tr("Requires GSettings (org.gnome.desktop.wm.preferences).")
            Toggle {
                label: I18n.tr("Flash the screen when an alert sound occurs")
                enabled: page.gsettingsAvailable
                checked: page.visualBell
                onToggled: v => page.setFlash(v)
            }
        }
        Field {
            title: I18n.tr("Play stereo audio as mono")
            subtitle: page.audioAvailable
                      ? (page.audioError !== ""
                         ? page.audioError
                         : (page.monoActive
                            ? I18n.tr("Active via PipeWire mono remap sink (lerp_a11y_mono).")
                            : I18n.tr("Combines left and right channels into a single mono output.")))
                      : (page.statusChecked
                         ? I18n.tr("PipeWire / PulseAudio (pactl) is unavailable in this session.")
                         : I18n.tr("Checking audio session\u2026"))
            Toggle {
                label: I18n.tr("Play stereo audio as mono")
                enabled: page.audioAvailable && !page.audioBusy
                checked: page.monoActive
                onToggled: v => page.setMono(v)
            }
        }
    }

    Card {
        Field {
            title: I18n.tr("Sound settings")
            subtitle: I18n.tr("System volume, alert sounds and output balance can be adjusted in Sound settings.")
            Button {
                text: I18n.tr("Sound Settings\u2026")
                onClicked: if (page.ctx) page.ctx.push("sound")
            }
        }
    }
}
