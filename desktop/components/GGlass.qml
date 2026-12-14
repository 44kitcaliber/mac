import QtQuick
import Lerp.Core
import Lerp.System

Item {
    id: gg

    required property var gx
    property real cornerR: 22
    property bool analytical: gx && gx.analytical !== undefined ? gx.analytical : true
    readonly property bool useAnalytical: gg.analytical && bd.available && !gg.gx.solid && GlassPolicy.nativeMaterial

    BackdropShape {
        id: bd
        anchors.fill: parent
        radius: gg.cornerR
        active: gg.analytical && !gg.gx.solid && GlassPolicy.nativeMaterial
    }

    Rectangle {
        anchors.fill: parent
        radius: gg.cornerR
        color: gg.gx.solid
            ? (gg.gx.dark ? "#1b1b1d" : "#f3f3f5")
            : (gg.useAnalytical ? "transparent" : GlassPolicy.paneColor(gg.gx.dark, gg.gx.tint))
        border.width: gg.gx.solid || GlassPolicy.nativeLiquid ? 0 : 1
        border.color: Qt.rgba(0, 0, 0, gg.gx.dark ? 0.35 : 0.14)

        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            visible: gg.gx.whiteEdge && !GlassPolicy.nativeLiquid
            radius: Math.max(0, gg.cornerR - 1)
            color: "transparent"
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, gg.gx.dark ? 0.12 : 0.35)
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: gg.gx.veil > 0.001 && !GlassPolicy.nativeLiquid && !gg.gx.solid
        radius: gg.cornerR
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: Qt.rgba(0, 0, 0, 0.35 * gg.gx.veil)
            }
            GradientStop {
                position: 1.0
                color: Qt.rgba(0, 0, 0, 0.55 * gg.gx.veil)
            }
        }
    }
}
