import QtQuick
import UI
import Lerp.Core.I18n

Item {
    id: hero

    property bool builtIn: true
    property url wallpaperUrl: ""
    property string title: ""
    property var monitor: null
    property real maxTextWidth: 640

    width: parent ? parent.width : 0
    height: col.height + 16

    Column {
        id: col
        anchors.horizontalCenter: parent.horizontalCenter
        y: 4
        spacing: 8

        DevicePicture {
            anchors.horizontalCenter: parent.horizontalCenter
            kind: hero.builtIn ? "laptop" : "desktop"
            source: hero.wallpaperUrl
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(implicitWidth, hero.maxTextWidth)
            horizontalAlignment: Text.AlignHCenter
            text: hero.title
            color: Theme.colors.text
            font.family: Theme.fontForWeight(Font.DemiBold)
            font.weight: Font.DemiBold
            font.pixelSize: Theme.type.body
            topPadding: 0
            leftPadding: 0
        }
        Label {
            visible: hero.monitor !== null
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(implicitWidth, hero.maxTextWidth)
            horizontalAlignment: Text.AlignHCenter
            text: hero.monitor
                ? (hero.monitor.name + " · " + hero.monitor.width + " × " + hero.monitor.height
                   + " @ " + Math.round(hero.monitor.refreshRate) + I18n.tr(" Hz"))
                : ""
            color: Theme.colors.text2
            font.pixelSize: Theme.type.small
            topPadding: 0
            leftPadding: 0
        }
    }
}
