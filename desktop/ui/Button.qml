import QtQuick

Item {
    id: root

    property string text: ""
    property string variant: ""
    property string kind: ""
    property string size: "regular"
    property string description: ""

    // variant is the current name; kind stays for older call sites.
    readonly property string effectiveVariant: variant !== "" ? variant : (kind !== "" ? kind : "secondary")
    readonly property bool primary: effectiveVariant === "primary"
    readonly property bool ghost: effectiveVariant === "ghost"
    readonly property bool destructive: effectiveVariant === "destructive"
    readonly property bool pressed: mouse.pressed && mouse.containsMouse && !mouse.cancelled

    readonly property bool isSmall: size === "small"
    readonly property bool isLarge: size === "large"
    readonly property int labelSize: isSmall ? Theme.type.footnote : Theme.type.body
    readonly property int allowance: isSmall ? 18 : 26
    readonly property real cornerRadius: isSmall ? 5 : (isLarge ? 8 : Theme.control.buttonRadius)

    signal clicked()

    implicitWidth: metrics.advanceWidth + allowance
    implicitHeight: isSmall ? Theme.size.small
                  : isLarge ? Theme.size.large
                  : size === "regular" ? Math.min(Theme.size.regular, Theme.control.buttonHeight)
                  : 0
    width: implicitWidth
    height: implicitHeight
    opacity: enabled ? 1 : 0.45
    activeFocusOnTab: enabled

    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.description: description
    Accessible.focusable: enabled
    Accessible.focused: activeFocus
    Accessible.pressed: pressed
    Accessible.onPressAction: if (root.enabled) root.clicked()

    TextMetrics {
        id: metrics
        font: label.font
        text: root.text
    }

    Rectangle {
        id: background
        anchors.fill: parent
        radius: root.cornerRadius
        antialiasing: true
        color: root.primary ? Theme.accent
             : root.ghost ? (mouse.containsMouse ? Theme.colors.hover : "transparent")
             : root.destructive ? Qt.rgba(Theme.colors.danger.r, Theme.colors.danger.g, Theme.colors.danger.b,
                                          mouse.containsMouse ? 0.22 : 0.14)
             : (root.pressed ? Theme.colors.buttonPressed : Theme.colors.button)
        border.width: (root.primary || root.ghost) ? 0 : 1
        border.color: Theme.colors.buttonBorder
        Behavior on color {
            ColorAnimation { duration: Theme.fast }
        }
    }

    // Top rim highlight for secondary buttons in dark mode.
    Rectangle {
        visible: !root.primary && !root.ghost && !root.destructive && Theme.dark
        x: background.radius
        width: parent.width - 2 * background.radius
        height: 1
        color: Qt.rgba(1, 1, 1, 0.05)
    }

    Text {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: root.primary ? Theme.colors.onAccent
             : root.destructive ? Theme.colors.danger
             : Theme.colors.text
        font.pixelSize: root.labelSize
        font.weight: Font.Normal
        font.family: Theme.fontForWeight(Font.Normal)
        wrapMode: Text.NoWrap
        Accessible.ignored: true
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        cursorShape: Qt.PointingHandCursor

        // A gesture that leaves the control is a cancel, not a click.
        property bool cancelled: false

        onPressed: cancelled = false
        onExited: if (pressed) cancelled = true
        onClicked: {
            if (cancelled)
                return;
            root.forceActiveFocus();
            root.clicked();
        }
    }

    Keys.onPressed: function (event) {
        if (!root.enabled)
            return;
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            event.accepted = true;
            root.clicked();
        }
    }

    FocusRing {
        target: root
        margin: -3
        radius: background.radius + 3
    }
}
