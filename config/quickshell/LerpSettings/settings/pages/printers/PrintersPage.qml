import QtQuick
import UI
import Quickshell
import Quickshell.Io
import "../.."
import LerpCore
import LerpCore.I18n

PageBase {
    id: page
    title: I18n.tr("Printers & Scanners")
    description: I18n.tr("CUPS queues, default printer, paper size and scanners.")
    helpLabel: I18n.tr("Printers Help")
    helpUrl: "http://localhost:631/help/"
    footerLeft: [
        Button {
            visible: page.queues.length > 0 || page.cupsError !== ""
            text: I18n.tr("Refresh")
            onClicked: page.refresh()
        }
    ]
    footerRight: [
        Button {
            text: I18n.tr("Open CUPS")
            onClicked: Quickshell.execDetached(["xdg-open", "http://localhost:631"])
        },
        Button {
            text: I18n.tr("Add Printer, Scanner or Fax…")
            onClicked: Quickshell.execDetached(["sh", "-c",
                "command -v system-config-printer >/dev/null 2>&1 && exec system-config-printer; exec xdg-open http://localhost:631"])
        }
    ]

    readonly property string printersScript: Paths.asset("printers-ctl.sh")

    property var queues: []
    property var scanners: []
    property string defaultPrinter: ""
    property string paperSize: "A4"
    property string cupsError: ""
    property string actionError: ""
    property bool busy: false

    property string selectedPrinterName: ""
    property var selectedJobs: []

    readonly property var selectedPrinter: {
        for (var i = 0; i < page.queues.length; i++) {
            if (page.queues[i].name === page.selectedPrinterName) return page.queues[i];
        }
        return null;
    }

    readonly property var paperCodes: ["A4", "Letter", "Legal"]
    readonly property var paperLabels: [I18n.tr("A4"), I18n.tr("US Letter"), I18n.tr("US Legal")]
    readonly property int paperIndex: {
        var i = page.paperCodes.indexOf(page.paperSize);
        return i < 0 ? 0 : i;
    }

    readonly property var defaultPrinterModel: {
        var out = [I18n.tr("Last Printer Used")];
        for (var i = 0; i < page.queues.length; i++) out.push(page.queues[i].name);
        return out;
    }
    readonly property int defaultPrinterIndex: {
        if (page.defaultPrinter === "") return 0;
        for (var i = 0; i < page.queues.length; i++) {
            if (page.queues[i].name === page.defaultPrinter) return i + 1;
        }
        return 0;
    }

    function refresh() {
        if (!statusProc.running) statusProc.running = true;
        if (!scannerProc.running) scannerProc.running = true;
        if (printerSheet.visible && page.selectedPrinterName !== "" && !jobsProc.running) {
            jobsProc.command = ["sh", page.printersScript, "jobs", page.selectedPrinterName];
            jobsProc.running = true;
        }
    }

    function act(action, arg) {
        if (page.busy || arg === "") return;
        page.actionError = "";
        page.busy = true;
        actionProc.command = ["sh", page.printersScript, action, arg];
        actionProc.running = true;
    }

    function chooseDefaultPrinter(index) {
        if (index <= 0) return;
        var q = page.queues[index - 1];
        if (q && q.name) page.act("set-default", q.name);
    }

    function setPaperSize(index) {
        var code = page.paperCodes[index];
        if (!code) return;
        page.paperSize = code;
        page.act("set-paper", code);
    }

    function openPrinterSheet(printer) {
        if (!printer || !printer.name) return;
        page.selectedPrinterName = printer.name;
        page.selectedJobs = [];
        page.actionError = "";
        jobsProc.command = ["sh", page.printersScript, "jobs", printer.name];
        jobsProc.running = true;
        printerSheet.open();
    }

    Component.onCompleted: page.refresh()

    Timer {
        interval: 7000
        repeat: true
        running: page.ctx && page.ctx.dock && page.ctx.dock.settingsOpen
        onTriggered: if (!statusProc.running) statusProc.running = true
    }

    Process {
        id: statusProc
        command: ["sh", page.printersScript, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var d = JSON.parse(String(text || "{}"));
                    page.cupsError = d.cupsError ? String(d.cupsError) : "";
                    page.defaultPrinter = d.defaultPrinter ? String(d.defaultPrinter) : "";
                    if (d.paperSize) page.paperSize = String(d.paperSize);
                    page.queues = Array.isArray(d.queues) ? d.queues : [];
                } catch (e) {
                    page.queues = [];
                }
            }
        }
    }

    Process {
        id: scannerProc
        command: ["sh", page.printersScript, "scanners"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var list = JSON.parse(String(text || "[]"));
                    page.scanners = Array.isArray(list) ? list : [];
                } catch (e) { page.scanners = []; }
            }
        }
    }

    Process {
        id: jobsProc
        command: []
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var list = JSON.parse(String(text || "[]"));
                    page.selectedJobs = Array.isArray(list) ? list : [];
                } catch (e) { page.selectedJobs = []; }
            }
        }
    }

    Process {
        id: actionProc
        command: []
        onExited: (code, status) => {
            page.busy = false;
            if (code !== 0) page.actionError = I18n.tr("The printer operation failed. CUPS may need authorisation.");
            page.refresh();
        }
    }

    Card {
        Field {
            title: I18n.tr("Default printer")
            SPopUp {
                label: I18n.tr("Default printer")
                model: page.defaultPrinterModel
                current: page.defaultPrinterIndex
                enabled: page.queues.length > 0 && !page.busy
                onActivated: i => page.chooseDefaultPrinter(i)
            }
        }
        Field {
            title: I18n.tr("Default paper size")
            SPopUp {
                label: I18n.tr("Default paper size")
                model: page.paperLabels
                current: page.paperIndex
                enabled: !page.busy
                onActivated: i => page.setPaperSize(i)
            }
        }
    }

    Card {
        Repeater {
            model: page.queues
            delegate: Field {
                required property var modelData
                clickable: true
                title: modelData.name
                subtitle: (modelData.paused ? I18n.tr("Paused") : I18n.tr(modelData.status || "Idle"))
                          + (modelData.name === page.defaultPrinter ? " · " + I18n.tr("Default") : "")
                          + (modelData.jobs > 0 ? " · " + modelData.jobs + " " + (modelData.jobs === 1 ? I18n.tr("job") : I18n.tr("jobs")) : "")
                onClicked: page.openPrinterSheet(modelData)

                leading: Glyph {
                    width: 24
                    height: 24
                    radius: 6
                    wg: "printer"
                    c1: Theme.colors.ctrlSel
                    c2: Theme.colors.surfaceHigh
                }

                Row {
                    spacing: 10
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 8
                        height: 8
                        radius: 4
                        color: modelData.paused ? Theme.colors.warn : Theme.colors.ok
                    }
                    InfoButton {
                        anchors.verticalCenter: parent.verticalCenter
                        label: I18n.tr("Printer details")
                        onClicked: page.openPrinterSheet(modelData)
                    }
                }
            }
        }

        Item {
            visible: page.queues.length === 0
            width: parent.width
            height: Theme.control.row
            Label {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: I18n.tr("No Printers")
                secondary: true
                leftPadding: 0
                topPadding: 0
                font.pixelSize: Theme.type.body
            }
        }
    }

    Section {
        visible: page.scanners.length > 0
        title: I18n.tr("Scanners")

        Repeater {
            model: page.scanners
            delegate: Field {
                required property var modelData
                title: modelData.name
                subtitle: modelData.device
                leading: Glyph {
                    width: 24
                    height: 24
                    radius: 6
                    wg: "printer"
                    c1: Theme.colors.ctrlSel
                    c2: Theme.colors.surfaceHigh
                }
            }
        }
    }

    Label {
        visible: page.cupsError !== ""
        text: page.cupsError
        secondary: true
        wrapMode: Text.WordWrap
    }

    Label {
        visible: page.actionError !== ""
        text: page.actionError
        color: Theme.colors.danger
        wrapMode: Text.WordWrap
    }

    Sheet {
        id: printerSheet
        title: page.selectedPrinter ? page.selectedPrinter.name : I18n.tr("Printer")
        primaryText: I18n.tr("Done")
        sheetWidth: 480

        Card {
            Field {
                title: I18n.tr("Status")
                subtitle: page.selectedPrinter
                          ? (page.selectedPrinter.paused ? I18n.tr("Paused") : I18n.tr(page.selectedPrinter.status || "Idle"))
                          : ""
                Button {
                    text: page.selectedPrinter && page.selectedPrinter.paused ? I18n.tr("Resume") : I18n.tr("Pause")
                    enabled: !page.busy && !!page.selectedPrinter
                    onClicked: if (page.selectedPrinter) page.act(page.selectedPrinter.paused ? "resume" : "pause", page.selectedPrinter.name)
                }
            }
            Field {
                title: I18n.tr("Default printer")
                subtitle: page.selectedPrinter && page.defaultPrinter === page.selectedPrinter.name
                          ? I18n.tr("This printer is the system default")
                          : I18n.tr("Use when an application does not choose a queue")
                Button {
                    text: I18n.tr("Set as Default")
                    enabled: !page.busy && !!page.selectedPrinter && page.defaultPrinter !== page.selectedPrinter.name
                    onClicked: if (page.selectedPrinter) page.act("set-default", page.selectedPrinter.name)
                }
            }
        }

        Section {
            title: I18n.tr("Print Queue")
            headerAccessory: Button {
                text: I18n.tr("Cancel All Jobs")
                variant: "destructive"
                enabled: !page.busy && !!page.selectedPrinter && page.selectedJobs.length > 0
                onClicked: if (page.selectedPrinter) page.act("cancel", page.selectedPrinter.name)
            }

            Repeater {
                model: page.selectedJobs
                delegate: Field {
                    required property var modelData
                    title: modelData.id
                    subtitle: (modelData.owner ? modelData.owner + " · " : "") + (modelData.size || "")
                }
            }
            Field {
                visible: page.selectedJobs.length === 0
                title: I18n.tr("No pending jobs")
                subtitle: I18n.tr("The queue for this printer is empty.")
            }
        }
    }
}
