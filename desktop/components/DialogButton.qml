// Pill action button tuned for Lerp Liquid Glass system dialogs.
import QtQuick
import UI

Item {
    id: root

    property string text: ""
    property string variant: "secondary"   // "primary" | "secondary" | "destructive" | "ghost"
    property bool pill: true

    signal clicked()

    readonly property bool isPrimary: variant === "primary"
    readonly property bool isDestructive: variant === "destructive"
    readonly property bool isGhost: variant === "ghost"

    implicitWidth: Math.max(76, lbl.implicitWidth + 32)
    implicitHeight: 34
    width: implicitWidth
    height: implicitHeight
    opacity: enabled ? 1 : 0.45

    Rectangle {
        anchors.fill: parent
        radius: root.pill ? height / 2 : 10
        color: {
            if (root.isPrimary)
                return ma.pressed ? Qt.darker(Theme.accent, 1.12) : (ma.containsMouse ? Qt.lighter(Theme.accent, 1.10) : Theme.accent);
            if (root.isDestructive)
                return ma.pressed ? "#d6362c" : (ma.containsMouse ? "#ff5c52" : "#ff453a");
            if (root.isGhost)
                return ma.containsMouse ? (Theme.dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.06)) : "transparent";
            return ma.pressed
                ? (Theme.dark ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(0, 0, 0, 0.14))
                : (ma.containsMouse
                    ? (Theme.dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.10))
                    : (Theme.dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.06)));
        }
        border.width: (root.isPrimary || root.isDestructive || root.isGhost) ? 0 : 1
        border.color: Theme.dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.08)

        Behavior on color { ColorAnimation { duration: Theme.fast } }
    }

    Text {
        id: lbl
        anchors.centerIn: parent
        text: root.text
        font.family: Theme.fontForWeight((root.isPrimary || root.isDestructive) ? Font.DemiBold : Font.Medium)
        font.pixelSize: 13
        font.weight: (root.isPrimary || root.isDestructive) ? Font.DemiBold : Font.Medium
        color: (root.isPrimary || root.isDestructive)
            ? "#ffffff"
            : (Theme.dark ? Qt.rgba(1, 1, 1, 0.90) : Qt.rgba(0, 0, 0, 0.84))
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (root.enabled) root.clicked()
    }
}
