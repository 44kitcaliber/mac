import QtQuick

// Captures a key chord in Hyprland bind format; Escape cancels, Backspace/Delete clears.
Item {
    id: rec
    property string chord: ""
    property string placeholder: "none"
    property string recordingPrompt: "Press shortcut…"
    property bool recording: false
    property bool modified: false
    property bool minimal: true
    property string label: "Keyboard shortcut"
    signal chordRecorded(string newChord)
    signal recordingChangedByUser(bool active)

    implicitWidth: Math.max(minimal ? 48 : 72, pillText.implicitWidth + (minimal ? 14 : 18))
    implicitHeight: 24
    width: implicitWidth
    height: implicitHeight
    opacity: enabled ? 1 : 0.45

    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: rec.label + ": " + rec.displayText
    Accessible.focusable: true
    Accessible.focused: rec.activeFocus
    Accessible.onPressAction: rec.startRecording()

    onActiveFocusChanged: {
        if (!activeFocus && rec.recording) rec.stopRecording();
    }

    function startRecording() {
        if (!rec.enabled) return;
        rec.recording = true;
        rec.forceActiveFocus();
        rec.recordingChangedByUser(true);
    }

    function stopRecording() {
        if (!rec.recording) return;
        rec.recording = false;
        rec.recordingChangedByUser(false);
    }

    readonly property var displayNames: ({
        SUPER: "Super", META: "Super", CTRL: "Ctrl", CONTROL: "Ctrl",
        ALT: "Alt", SHIFT: "Shift", RETURN: "Return", SPACE: "Space",
        TAB: "Tab", PRINT: "Print", COMMA: ",", PERIOD: ".",
        SLASH: "/", MINUS: "-", EQUAL: "=",
        XF86MONBRIGHTNESSUP: "Brightness Up",
        XF86MONBRIGHTNESSDOWN: "Brightness Down"
    })

    function formatDisplay(raw) {
        var s = String(raw || "").trim();
        if (s === "") return rec.placeholder;
        var parts = s.split("+").map(function (p) { return p.trim(); }).filter(Boolean);
        var out = [];
        for (var i = 0; i < parts.length; i++) {
            var tok = parts[i];
            var mapped = rec.displayNames[tok.toUpperCase()];
            if (mapped !== undefined) out.push(mapped);
            else if (tok.length === 1) out.push(tok.toUpperCase());
            else out.push(tok);
        }
        return out.join(" + ");
    }

    function keyNameFromQt(key) {
        if (key >= Qt.Key_A && key <= Qt.Key_Z) return String.fromCharCode(65 + (key - Qt.Key_A));
        if (key >= Qt.Key_0 && key <= Qt.Key_9) return String.fromCharCode(48 + (key - Qt.Key_0));
        if (key >= Qt.Key_F1 && key <= Qt.Key_F12) return "F" + (key - Qt.Key_F1 + 1);
        switch (key) {
            case Qt.Key_Return: case Qt.Key_Enter: return "Return";
            case Qt.Key_Space: return "Space";
            case Qt.Key_Tab: case Qt.Key_Backtab: return "TAB";
            case Qt.Key_Print: return "PRINT";
            case Qt.Key_Comma: return "comma";
            case Qt.Key_Period: return "period";
            case Qt.Key_Slash: return "slash";
            case Qt.Key_Semicolon: return "semicolon";
            case Qt.Key_Minus: return "minus";
            case Qt.Key_Equal: return "equal";
            case Qt.Key_BracketLeft: return "bracketleft";
            case Qt.Key_BracketRight: return "bracketright";
            case Qt.Key_QuoteLeft: return "grave";
            case Qt.Key_Left: return "left";
            case Qt.Key_Right: return "right";
            case Qt.Key_Up: return "up";
            case Qt.Key_Down: return "down";
            case Qt.Key_Home: return "Home";
            case Qt.Key_End: return "End";
            case Qt.Key_PageUp: return "Page_Up";
            case Qt.Key_PageDown: return "Page_Down";
            case Qt.Key_Insert: return "Insert";
        }
        return "";
    }

    readonly property string displayText: rec.recording ? rec.recordingPrompt : rec.formatDisplay(rec.chord)

    Rectangle {
        id: pill
        anchors.fill: parent
        radius: Theme.control.buttonRadius
        color: rec.recording
            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.22)
            : (ma.containsMouse
               ? Theme.colors.hover
               : (rec.minimal ? "transparent" : Theme.colors.ctrl))
        border.width: rec.recording ? 1.5 : (rec.minimal && !ma.containsMouse && !rec.modified ? 0 : 1)
        border.color: rec.recording
            ? Theme.accent
            : (rec.modified ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.55) : Theme.colors.sep)

        Text {
            id: pillText
            anchors.centerIn: parent
            text: rec.displayText
            color: rec.recording
                ? Theme.accent
                : (rec.chord === "" ? Theme.colors.text3 : (rec.minimal ? Theme.colors.text2 : Theme.colors.text))
            font.family: Theme.fontForWeight(rec.recording ? Font.DemiBold : Font.Medium)
            font.weight: rec.recording ? Font.DemiBold : Font.Medium
            font.pixelSize: Theme.type.footnote
        }
    }

    FocusRing {
        target: rec
        visible: rec.activeFocus && !rec.recording
        margin: -2
        radius: Theme.control.buttonRadius + 2
        lineWidth: 2
        ringOpacity: 0.8
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: rec.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (rec.recording) rec.stopRecording();
            else rec.startRecording();
        }
    }

    Keys.onPressed: event => {
        if (!rec.recording) {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                event.accepted = true;
                rec.startRecording();
            }
            return;
        }
        event.accepted = true;
        // Ignore bare modifier presses until the actual key arrives.
        if (event.key === Qt.Key_Control || event.key === Qt.Key_Shift
            || event.key === Qt.Key_Alt || event.key === Qt.Key_Meta
            || event.key === Qt.Key_Super_L || event.key === Qt.Key_Super_R
            || event.key === Qt.Key_AltGr) {
            return;
        }
        if (event.key === Qt.Key_Escape && event.modifiers === Qt.NoModifier) {
            rec.stopRecording();
            return;
        }
        if ((event.key === Qt.Key_Backspace || event.key === Qt.Key_Delete) && event.modifiers === Qt.NoModifier) {
            rec.stopRecording();
            rec.chordRecorded("");
            return;
        }
        var keyName = rec.keyNameFromQt(event.key);
        if (keyName === "") return;
        var mods = [];
        if (event.modifiers & Qt.MetaModifier) mods.push("SUPER");
        if (event.modifiers & Qt.ControlModifier) mods.push("CTRL");
        if (event.modifiers & Qt.AltModifier) mods.push("ALT");
        if (event.modifiers & Qt.ShiftModifier) mods.push("SHIFT");
        // Require a modifier except for function keys and PrintScreen.
        var bareOk = (event.key >= Qt.Key_F1 && event.key <= Qt.Key_F12) || event.key === Qt.Key_Print;
        if (mods.length === 0 && !bareOk) return;
        mods.push(keyName);
        var formatted = mods.join(" + ");
        rec.stopRecording();
        rec.chordRecorded(formatted);
    }
}
