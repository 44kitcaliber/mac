import QtQuick

GlassSlider {
    id: root

    property string label: ""
    property string description: ""
    property var resetValue: undefined
    // "link": a "Reset to default" link under the track; "icon": a small revert arrow left of
    // the track that shows only while the value differs from resetValue (macOS-style).
    property string resetStyle: "link"
    readonly property bool canReset: root.resetValue !== undefined && Math.abs(root.value - Number(root.resetValue)) > Math.max(1e-6, Math.abs(root.to - root.from) * 0.004)

    fg: Theme.colors.text
    fillColor: Theme.accent
    knobColor: Theme.colors.knob
    knobSize: 1.2
    pressGrow: 0.8
    trackColor: Theme.colors.track
    labelColor: Theme.colors.text2
    fontFamily: Theme.fontFamily
    dark: Theme.dark
    baseColor: Theme.colors.card
    glass: Theme.glassEnabled

    height: (root.leftLabel !== "" || root.rightLabel !== "" || (root.resetValue !== undefined && root.resetStyle === "link")) ? 40 : 22

    Accessible.role: Accessible.Slider
    Accessible.name: root.label !== "" ? root.label : (root.leftLabel !== "" ? root.leftLabel : "Slider")
    Accessible.description: root.description
    Accessible.onPressAction: root.forceActiveFocus()

    function reset() {
        if (root.canReset)
            root.commit(Number(root.resetValue));
    }

    function resetToDefault() {
        if (!root.canReset)
            return false;
        root.reset();
        return true;
    }

    Text {
        id: resetLink
        y: 25
        anchors.horizontalCenter: parent.horizontalCenter
        text: "Reset to default"
        color: Theme.accent
        font.family: root.fontFamily
        font.pixelSize: Theme.type.small
        font.underline: resetArea.containsMouse
        opacity: root.canReset && root.resetStyle === "link" ? 1 : 0
        visible: opacity > 0
        Accessible.role: Accessible.Button
        Accessible.name: "Reset to default"
        Accessible.ignored: !root.canReset || root.resetStyle !== "link"
        Accessible.onPressAction: root.reset()

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.fast
            }
        }

        MouseArea {
            id: resetArea
            anchors.fill: parent
            anchors.margins: -4
            enabled: root.canReset
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.reset()
        }
    }

    Item {
        id: resetIcon
        x: -16
        y: root.cy - 8
        width: 16
        height: 16
        opacity: root.canReset && root.resetStyle === "icon" ? (resetIconArea.containsMouse ? 1 : 0.75) : 0
        visible: opacity > 0
        Accessible.role: Accessible.Button
        Accessible.name: "Reset to default"
        Accessible.ignored: !visible
        Accessible.onPressAction: root.reset()

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.fast
            }
        }

        WGlyph {
            anchors.centerIn: parent
            width: 12
            height: 12
            kind: "reset"
            color: resetIconArea.containsMouse ? Theme.accent : Theme.colors.text2
        }

        MouseArea {
            id: resetIconArea
            anchors.fill: parent
            anchors.margins: -3
            enabled: root.canReset && root.resetStyle === "icon"
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.reset()
        }
    }
}
