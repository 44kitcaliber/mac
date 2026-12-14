import QtQuick
import UI

Item {
    property string emoji: ""
    property string symbol: ""
    property color badgeColor: Qt.rgba(0, 0, 0, 0.34)
    property real emojiPx: 22
    property real symbolSize: 32

    Text {
        visible: parent.emoji !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.34)
        text: parent.emoji
        font.pixelSize: parent.emojiPx
    }

    DesktopGlyph {
        visible: parent.emoji === "" && parent.symbol !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.35)
        width: parent.symbolSize; height: width
        kind: parent.symbol
        color: parent.badgeColor
    }
}
