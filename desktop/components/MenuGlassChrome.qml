import QtQuick
import QtQuick.Effects
import UI
import Lerp.Core

// Tahoe menu chrome shared by the bar menus (MenuPopoverBase) and the desktop context menu:
// drop shadow, Liquid Glass with the menu tint (GlassPolicy) and the two 1 px outlines.
Item {
    id: chrome

    property bool dark: true
    property real glassTint: GlassPolicy.opacity
    property real radius: 12

    anchors.fill: parent

    // Menu drop shadow (Tahoe: Gaussian sigma 7.5, dy +4, peak 0.23 L / 0.29 D). RectangularShadow
    // peaks at about 0.83x its colour alpha; glass.menuShadow scales it (Lerp 1, Tahoe preset 1.2).
    RectangularShadow {
        z: -1
        anchors.fill: parent
        radius: chrome.radius
        blur: 18
        spread: 0.5
        offset: Qt.vector2d(0, 4)
        visible: GlassPolicy.menuShadow > 0
        color: Qt.rgba(0, 0, 0, Math.min(1, (chrome.dark ? 0.30 : 0.24) * GlassPolicy.menuShadow))
    }

    LGlass {
        anchors.fill: parent
        dark: chrome.dark
        cornerR: chrome.radius
        tint: GlassPolicy.menuTint(chrome.glassTint, chrome.dark)
        materialTint: GlassPolicy.menuMaterialTint(chrome.glassTint, chrome.dark)
    }

    // Tahoe 1px outer outline (dark ~0.87, light ~0.20) + 1px inner glass rim.
    Rectangle {
        z: 2
        anchors.fill: parent
        anchors.margins: -1
        radius: chrome.radius + 1
        color: "transparent"
        border.width: 1
        border.color: chrome.dark ? Qt.rgba(0, 0, 0, 0.87) : Qt.rgba(0, 0, 0, 0.20)
    }

    Rectangle {
        z: 2
        anchors.fill: parent
        radius: chrome.radius
        color: "transparent"
        border.width: 1
        border.color: chrome.dark ? Qt.rgba(1, 1, 1, 0.24) : Qt.rgba(1, 1, 1, 0.45)
    }
}
