import QtQuick
import UI

Item {
    id: root

    required property var t
    property real value: 0
    property string leftKind: "sun"
    property string rightKind: "sun"
    property real leftLevel: 1
    property real rightLevel: 3
    property var gx: null
    property bool tileHover: false
    property bool alwaysShowKnob: false
    property bool showRightIcon: true

    signal moved(real v)

    readonly property real trackX: 28
    readonly property real trackW: Math.max(1, width - (showRightIcon ? 56 : 32))
    readonly property real fillW: Math.max(0, Math.min(1, value)) * trackW
    readonly property color trackCol: root.t.dark ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(0, 0, 0, 0.16)
    readonly property color fillCol: (root.t && root.t.accent) ? root.t.accent : (root.t.dark ? "#0A84FF" : "#007AFF")

    property real hoverT: (ma.containsMouse || ma.pressed || tileHover || alwaysShowKnob) ? 1 : 0
    property real pressT: ma.pressed ? 1 : 0
    property real _prevValue: value
    property real velTarget: 0
    property real vel: velTarget

    height: 24

    Behavior on hoverT {
        NumberAnimation {
            duration: Theme.reduceMotion ? 0 : Theme.fast
            easing.type: Easing.OutBack
            easing.overshoot: 2.2
        }
    }

    Behavior on pressT {
        NumberAnimation {
            duration: Theme.reduceMotion ? 0 : Theme.fast
            easing.type: Easing.OutBack
            easing.overshoot: 3.0
        }
    }

    Behavior on vel {
        enabled: !Theme.reduceMotion
        SpringAnimation {
            spring: 3.4
            damping: 0.2
            epsilon: 0.004
        }
    }

    Timer {
        id: settleTimer
        interval: 70
        onTriggered: root.velTarget = 0
    }

    onValueChanged: {
        var dv = value - _prevValue;
        _prevValue = value;
        if (Theme.reduceMotion || !ma.pressed)
            return;
        velTarget = Math.max(-1, Math.min(1, dv * 14));
        settleTimer.restart();
    }

    function emitAt(mx) {
        var v = Math.max(0, Math.min(1, (mx - root.trackX) / root.trackW));
        root.moved(v);
    }

    BarGlyph {
        x: 2
        anchors.verticalCenter: parent.verticalCenter
        width: 18
        height: 18
        kind: root.leftKind
        level: root.leftLevel
        color: root.t.fg
    }

    BarGlyph {
        visible: root.showRightIcon
        x: parent.width - 20
        anchors.verticalCenter: parent.verticalCenter
        width: 18
        height: 18
        kind: root.rightKind
        level: root.rightLevel
        color: root.t.fg
    }

    Rectangle {
        x: root.trackX
        anchors.verticalCenter: parent.verticalCenter
        width: root.trackW
        height: 4
        radius: 2
        color: root.trackCol
    }

    Rectangle {
        x: root.trackX
        anchors.verticalCenter: parent.verticalCenter
        width: root.fillW
        height: 4
        radius: 2
        color: root.fillCol
    }

    Item {
        id: knob
        width: 20 + 6 * root.pressT
        height: 13 + 3 * root.pressT
        x: root.trackX + root.fillW - width / 2 - root.vel * 4
        anchors.verticalCenter: parent.verticalCenter
        rotation: root.vel * 8
        opacity: Math.max(0, Math.min(1, Math.max(root.hoverT, root.pressT)))
        visible: opacity > 0.01

        transform: Scale {
            origin.x: knob.width / 2
            origin.y: knob.height / 2
            xScale: (0.75 + 0.25 * root.hoverT) * (1 + Math.abs(root.vel) * 0.14)
            yScale: (0.75 + 0.25 * root.hoverT) * (1 - Math.abs(root.vel) * 0.08)
        }

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: root.t.dark ? "#DBDBDB" : "#FFFFFF"
            opacity: root.gx !== null ? Math.max(0, 1 - root.pressT) : 1
        }

        Loader {
            anchors.fill: parent
            active: root.gx !== null && (ma.pressed || root.pressT > 0.01)
            opacity: Math.max(0, Math.min(1, root.pressT))

            sourceComponent: Item {
                anchors.fill: parent

                Item {
                    anchors.fill: parent
                    clip: true

                    readonly property real tStart: Math.max(0, root.trackX - knob.x)
                    readonly property real tEnd: Math.min(knob.width, root.trackX + root.trackW - knob.x)
                    readonly property real fEnd: Math.min(knob.width, root.trackX + root.fillW - knob.x)

                    Rectangle {
                        x: parent.tStart
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(0, parent.tEnd - parent.tStart)
                        height: 4
                        radius: 2
                        color: root.trackCol
                    }

                    Rectangle {
                        x: parent.tStart
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(0, parent.fEnd - parent.tStart)
                        height: 4
                        radius: 2
                        color: root.fillCol
                    }
                }

                GGlass {
                    anchors.fill: parent
                    gx: root.gx
                    cornerR: height / 2
                }

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    gradient: Gradient {
                        GradientStop {
                            position: 0.0
                            color: Qt.rgba(1, 1, 1, 0.35)
                        }
                        GradientStop {
                            position: 0.5
                            color: Qt.rgba(1, 1, 1, 0.0)
                        }
                        GradientStop {
                            position: 1.0
                            color: Qt.rgba(1, 1, 1, 0.14)
                        }
                    }
                }

                CornerBorder {
                    anchors.fill: parent
                    cornerR: height / 2
                    lineW: 0.8
                    amount: root.gx ? root.gx.borderAmount : 0
                }
            }
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        onPressed: function(mouse) {
            root.emitAt(mouse.x);
        }
        onPositionChanged: function(mouse) {
            if (pressed)
                root.emitAt(mouse.x);
        }
    }
}
