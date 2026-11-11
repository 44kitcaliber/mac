import QtQuick

Item {
    id: ghost

    property var entry: null
    property string iconSrc: ""
    property real px: 0
    property real py: 0
    property bool overDock: false
    property bool textWhite: false
    property string boldFont: ""
    property string fallbackIconSrc: ""

    signal dragStarted(var entry)
    signal dragMoved(real x, real y)
    signal dragDropped(bool pin, var entry)

    z: 51
    visible: entry !== null
    width: 64
    height: 64
    x: px - width / 2
    y: py - height / 2
    scale: overDock ? 1.14 : 1.05

    Behavior on scale {
        NumberAnimation {
            duration: 120
            easing.type: Easing.OutCubic
        }
    }

    function start(e, x, y, src) {
        entry = e;
        iconSrc = src || "";
        px = x;
        py = y;
        overDock = false;
        dragStarted(e);
    }

    function move(x, y) {
        px = x;
        py = y;
        dragMoved(x, y);
    }

    function drop(pin) {
        const e = entry;
        dragDropped(pin, e);
        entry = null;
        overDock = false;
    }

    Image {
        id: appPinIcon
        anchors.fill: parent
        source: ghost.iconSrc !== "" ? ghost.iconSrc : ghost.fallbackIconSrc
        sourceSize: Qt.size(128, 128)
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
        visible: source !== "" && status !== Image.Error
    }

    Text {
        visible: !appPinIcon.visible && ghost.entry !== null
        anchors.centerIn: parent
        text: ghost.entry ? ghost.entry.name.charAt(0).toUpperCase() : "?"
        color: ghost.textWhite ? "white" : "#1d1d1f"
        font.family: ghost.boldFont
        font.pixelSize: 26
    }
}
