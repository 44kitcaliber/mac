import QtQuick
import LerpCore
import "../.."

DesktopSheet {
    id: renameSheet
    z: 60
    property color accent: "#0A84FF"
    property var item: null
    title: I18n.tr("Rename")
    contentW: 340
    contentH: 56

    signal placementNeeded()
    signal renameSubmitted(string path, string newName)

    onCloseRequested: open = false

    function begin(it) {
        item = it;
        placementNeeded();
        nameIn.text = it.name;
        open = true;
        Qt.callLater(function () { nameIn.focusInput(true); });
    }

    function commit() {
        var it = item, t = nameIn.text.trim();
        open = false;
        if (!it || t === "" || t === it.name) return;
        renameSubmitted(it.path, t);
    }

    DesktopSheetInput {
        id: nameIn
        k: renameSheet.k
        darkMode: renameSheet.dark
        accent: renameSheet.accent
        fam: renameSheet.fam
        x: Math.round(16 * renameSheet.k); y: Math.round(2 * renameSheet.k)
        width: renameSheet.width - 2 * x
        onAccepted: renameSheet.commit()
        onEscapePressed: renameSheet.open = false
    }
}
