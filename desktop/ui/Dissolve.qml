import QtQuick

Item {
    id: root

    default property alias content: body.data
    property real progress: 0
    property int duration: 900
    property real pad: 70
    property real cardH: height

    signal done()

    function dissolve(delay) {
        delayTimer.interval = Math.max(1, delay || 1);
        delayTimer.restart();
    }

    Item {
        id: body
        width: root.width
        height: root.height
        enabled: root.progress <= 0
    }

    ShaderEffectSource {
        id: snapshot
        sourceItem: body
        sourceRect: Qt.rect(0, 0, root.width, root.cardH)
        width: root.width
        height: root.cardH
        live: root.progress <= 0
        hideSource: root.progress > 0
        visible: false
    }

    ShaderEffect {
        id: effect
        x: 0
        y: -root.pad
        width: root.width + root.pad
        height: root.cardH + root.pad
        visible: root.progress > 0
        fragmentShader: Qt.resolvedUrl("dust.frag.qsb")

        property var source: snapshot
        property real progress: root.progress
        property vector2d itemSize: Qt.vector2d(width, height)
        property vector2d cardSize: Qt.vector2d(root.width, root.cardH)
        property real pad: root.pad
        property real seed: Math.random()
    }

    Timer {
        id: delayTimer
        repeat: false
        onTriggered: {
            snapshot.scheduleUpdate();
            anim.restart();
        }
    }

    NumberAnimation {
        id: anim
        target: root
        property: "progress"
        from: 0
        to: 1
        duration: root.duration
        easing.type: Easing.InOutSine
        onFinished: root.done()
    }
}
