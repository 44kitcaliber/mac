pragma Singleton
import QtQuick

QtObject {
    readonly property url liquidGlassUrl: Qt.resolvedUrl("liquidglass.frag.qsb")
    readonly property url contourGlowUrl: Qt.resolvedUrl("contourglow.frag.qsb")
    readonly property url glassTextUrl: Qt.resolvedUrl("glasstext.frag.qsb")
}
