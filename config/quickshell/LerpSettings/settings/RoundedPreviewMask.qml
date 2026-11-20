import QtQuick
import QtQuick.Effects
import UI

Item {
    id: frame

    property real radius: 10
    property real textureScale: 2
    property color borderColor: Theme.colors.cardBorder
    default property alias content: contentHost.data

    Item {
        id: contentHost
        anchors.fill: parent
        visible: false
    }

    Rectangle {
        id: maskShape
        anchors.fill: parent
        radius: frame.radius
        color: "black"
        visible: false
    }

    ShaderEffectSource {
        id: contentTex
        sourceItem: contentHost
        width: frame.width
        height: frame.height
        textureSize: Qt.size(Math.ceil(frame.width * frame.textureScale), Math.ceil(frame.height * frame.textureScale))
        hideSource: true
        live: true
        smooth: true
        visible: false
    }

    ShaderEffectSource {
        id: maskTex
        sourceItem: maskShape
        width: frame.width
        height: frame.height
        textureSize: Qt.size(Math.ceil(frame.width * frame.textureScale), Math.ceil(frame.height * frame.textureScale))
        hideSource: true
        live: true
        smooth: true
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: contentTex
        maskEnabled: true
        maskSource: maskTex
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }

    Rectangle {
        anchors.fill: parent
        radius: frame.radius
        color: "transparent"
        border.width: 1
        border.color: frame.borderColor
    }
}
