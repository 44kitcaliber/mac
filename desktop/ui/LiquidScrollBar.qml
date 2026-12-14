import QtQuick

Item {
    id: root

    property Flickable flick: null
    property string material: "liquid"
    property bool dark: true
    property bool alwaysVisible: false
    property bool compact: false
    property string label: ""
    property string description: ""

    property bool awake: false

    readonly property real contentH: flick ? flick.contentHeight : 0
    readonly property real viewH: flick ? flick.height : 0
    readonly property real originY: flick ? flick.originY : 0
    readonly property real ratio: contentH > 0 ? Math.min(1, viewH / contentH) : 1
    readonly property real travel: Math.max(0, contentH - viewH)
    readonly property real inset: compact ? 2 : 3
    readonly property real trackH: Math.max(0, height - 2 * inset)
    readonly property real thumbMinH: compact ? 20 : 28
    readonly property real thumbH: trackH > 0 ? Math.max(Math.min(thumbMinH, trackH), trackH * ratio) : 0
    readonly property real thumbTravel: Math.max(0, trackH - thumbH)
    readonly property real progress: travel > 0 && flick ? Math.max(0, Math.min(1, (flick.contentY - originY) / travel)) : 0
    readonly property real thumbY: inset + progress * thumbTravel

    readonly property bool hot: mouse.containsMouse || mouse.pressed
    readonly property bool shown: visible && (awake || hot || alwaysVisible)
    readonly property bool glassCapsule: hot && material !== "opaque"

    function step(dir) {
        if (!flick || travel <= 0)
            return;
        var next = flick.contentY + dir * flick.height * 0.1;
        flick.contentY = Math.max(originY, Math.min(originY + travel, next));
    }

    function scrollToThumbY(ty) {
        if (!flick || thumbTravel <= 0)
            return;
        var clamped = Math.max(0, Math.min(thumbTravel, ty - inset));
        flick.contentY = originY + (clamped / thumbTravel) * travel;
    }

    width: compact ? 10 : 16
    implicitHeight: flick ? flick.height : 0
    visible: flick !== null && flick.visible && ratio < 0.999
    opacity: (awake || hot) ? 1 : (alwaysVisible ? 0.6 : 0)

    Behavior on opacity {
        NumberAnimation {
            duration: Theme.base
            easing.type: Easing.OutCubic
        }
    }

    Accessible.role: Accessible.ScrollBar
    Accessible.name: label !== "" ? label : "Scroll bar"
    Accessible.description: description
    Accessible.ignored: flick === null
    Accessible.onIncreaseAction: step(1)
    Accessible.onDecreaseAction: step(-1)

    Connections {
        target: root.flick
        enabled: root.flick !== null
        function onContentYChanged() {
            root.awake = true;
            sleepTimer.restart();
        }
    }

    Timer {
        id: sleepTimer
        interval: 900
        onTriggered: root.awake = false
    }

    Rectangle {
        id: thumb
        anchors.right: parent.right
        anchors.rightMargin: root.inset
        y: root.thumbY
        width: root.hot ? (root.width - 2 * root.inset) : (root.compact ? 3 : 4)
        height: root.thumbH
        radius: width / 2
        clip: true
        color: {
            if (root.material === "opaque")
                return root.dark ? Qt.rgba(1, 1, 1, mouse.pressed ? 0.62 : (root.hot ? 0.50 : 0.36)) : Qt.rgba(0, 0, 0, mouse.pressed ? 0.55 : (root.hot ? 0.42 : 0.28));
            if (root.hot)
                return root.dark ? Qt.rgba(1, 1, 1, mouse.pressed ? 0.42 : 0.30) : Qt.rgba(0, 0, 0, mouse.pressed ? 0.36 : 0.24);
            return root.dark ? Qt.rgba(1, 1, 1, 0.42) : Qt.rgba(0, 0, 0, 0.34);
        }
        border.width: root.glassCapsule ? 1 : 0
        border.color: root.dark ? Qt.rgba(1, 1, 1, 0.28) : Qt.rgba(1, 1, 1, 0.65)

        Behavior on width {
            NumberAnimation {
                duration: Theme.slow
                easing.type: Easing.OutCubic
            }
        }

        Rectangle {
            visible: root.glassCapsule
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.margins: 1
            width: Math.max(1, Math.round(parent.width * 0.35))
            radius: width / 2
            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: Qt.rgba(1, 1, 1, root.dark ? 0.32 : 0.55)
                }
                GradientStop {
                    position: 0.5
                    color: Qt.rgba(1, 1, 1, root.dark ? 0.14 : 0.25)
                }
                GradientStop {
                    position: 1.0
                    color: Qt.rgba(1, 1, 1, 0.0)
                }
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        acceptedButtons: root.shown ? Qt.LeftButton : Qt.NoButton

        property bool _dragging: false
        property real _dragOffset: 0

        onPressed: function(m) {
            root.awake = true;
            sleepTimer.restart();
            if (m.y >= root.thumbY && m.y <= root.thumbY + root.thumbH) {
                _dragging = true;
                _dragOffset = m.y - root.thumbY;
            } else {
                root.scrollToThumbY(m.y - root.thumbH / 2);
                _dragging = true;
                _dragOffset = root.thumbH / 2;
            }
        }

        onPositionChanged: function(m) {
            if (_dragging && (m.buttons & Qt.LeftButton)) {
                root.scrollToThumbY(m.y - _dragOffset);
                sleepTimer.restart();
            }
        }

        onReleased: _dragging = false
        onCanceled: _dragging = false

        // Pass scroll wheel through so the underlying Flickable handles inertia.
        onWheel: function(wheel) {
            wheel.accepted = false;
        }
    }
}
