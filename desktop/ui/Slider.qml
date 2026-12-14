import QtQuick

GlassSlider {
    id: root

    property string label: ""
    property string description: ""
    property var resetValue: undefined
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

    height: (root.leftLabel !== "" || root.rightLabel !== "" || root.resetValue !== undefined) ? 40 : 22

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
        opacity: root.canReset ? 1 : 0
        visible: opacity > 0
        Accessible.role: Accessible.Button
        Accessible.name: "Reset to default"
        Accessible.ignored: !root.canReset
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
}
