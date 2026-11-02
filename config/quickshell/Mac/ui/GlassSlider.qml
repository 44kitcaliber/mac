import QtQuick

Item {
    id: root

    property real from: 0
    property real to: 1
    property real value: 0
    property real stepSize: 0
    property int decimals: 3
    property real dragValue: 0
    readonly property real shownValue: pressed ? dragValue : value
    property string leftLabel: ""
    property string rightLabel: ""
    signal moved(real v)
    signal released()
    readonly property bool pressed: dragArea.pressed
    signal glassFailed()

    property color fg: "white"
    property color fillColor: fg
    property color knobColor: fg
    property color trackColor: Qt.rgba(1, 1, 1, 0.20)
    property color labelColor: Qt.rgba(1, 1, 1, 0.56)
    property string fontFamily: ""
    property color baseColor: "#2B2B2D"
    property bool dark: true
    property real knobSize: 1.0
    property real pressGrow: 1.0
    property bool tileHover: false
    property bool glass: false
    property url shaderUrl: Theme.glassShaderUrl
    property real glassLiquid: Theme.glassLiquid
    property real glassRim: Theme.glassRim
    property real glassGrain: Theme.glassGrain
    property real glassTint: Theme.glassTint
    property color borderTint: Theme.glassBorder
    property bool ownFocusRing: true

    readonly property real cy: 11
    readonly property real trackX: 14
    readonly property real trackW: Math.max(1, width - 28)
    readonly property real step: stepSize > 0 ? stepSize : Math.abs(to - from) / 100

    implicitWidth: 230
    implicitHeight: (leftLabel !== "" || rightLabel !== "") ? 40 : 22
    opacity: enabled ? 1 : 0.4

    activeFocusOnTab: true
    Accessible.role: Accessible.Slider
    Accessible.name: leftLabel !== "" ? leftLabel : "Slider"
    Accessible.pressed: pressed
    Accessible.focusable: true
    Accessible.focused: activeFocus
    Accessible.onPressAction: forceActiveFocus()
    Accessible.onIncreaseAction: nudge(1)
    Accessible.onDecreaseAction: nudge(-1)

    readonly property real _span: to - from
    readonly property real _targetFrac: Math.abs(_span) > 1e-9 ? Math.max(0, Math.min(1, (shownValue - from) / _span)) : 0
    property real _visualFrac: _targetFrac
    Behavior on _visualFrac {
        enabled: !root.pressed
        NumberAnimation {
            duration: Theme.fast
            easing.type: Easing.OutCubic
        }
    }

    property real _pressT: pressed ? 1 : 0
    Behavior on _pressT {
        NumberAnimation {
            duration: Theme.reduceMotion ? 0 : 180
            easing.type: Easing.OutCubic
        }
    }

    property real _hoverT: (dragArea.containsMouse || tileHover) ? 1 : 0
    Behavior on _hoverT {
        NumberAnimation {
            duration: Theme.fast
            easing.type: Easing.OutCubic
        }
    }

    property real _velTarget: 0
    property real _velSpring: _velTarget
    Behavior on _velSpring {
        enabled: !Theme.reduceMotion
        SpringAnimation {
            spring: 3.5
            damping: 0.28
            epsilon: 0.005
        }
    }

    readonly property real _refractMargin: 20

    function _clampAndRound(v) {
        var lo = Math.min(from, to);
        var hi = Math.max(from, to);
        var c = Math.max(lo, Math.min(hi, v));
        if (stepSize > 0) {
            c = from + Math.round((c - from) / stepSize) * stepSize;
            c = Math.max(lo, Math.min(hi, c));
        }
        var p = Math.pow(10, Math.max(0, decimals));
        return Math.round(c * p) / p;
    }

    function commit(v) {
        var next = _clampAndRound(v);
        moved(next);
        released();
    }

    function nudge(d) {
        var dir = to >= from ? 1 : -1;
        commit(value + d * dir * step);
    }

    function resetToDefault() {
        return false;
    }

    Keys.onPressed: function (event) {
        if (event.key === Qt.Key_Left || event.key === Qt.Key_Down) {
            nudge(-1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Up) {
            nudge(1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Home) {
            commit(from);
            event.accepted = true;
        } else if (event.key === Qt.Key_End) {
            commit(to);
            event.accepted = true;
        } else if (event.key === Qt.Key_PageUp) {
            nudge(10);
            event.accepted = true;
        } else if (event.key === Qt.Key_PageDown) {
            nudge(-10);
            event.accepted = true;
        } else if (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) {
            if (resetToDefault())
                event.accepted = true;
        }
    }

    Timer {
        id: velDecayTimer
        interval: 45
        onTriggered: root._velTarget = 0
    }

    Rectangle {
        id: trackBar
        x: root.trackX
        y: root.cy - 2
        width: root.trackW
        height: 4
        radius: 2
        color: root.trackColor
    }

    Rectangle {
        id: fillBar
        x: root.trackX
        y: root.cy - 2
        width: Math.max(0, root.trackW * root._visualFrac)
        height: 4
        radius: 2
        color: root.fillColor
    }

    Text {
        visible: root.leftLabel !== ""
        x: root.trackX
        y: 25
        text: root.leftLabel
        color: root.labelColor
        font.pixelSize: 11
        font.family: root.fontFamily !== "" ? root.fontFamily : Theme.fontFamily
    }

    Text {
        visible: root.rightLabel !== ""
        x: root.trackX + root.trackW - width
        y: 25
        text: root.rightLabel
        color: root.labelColor
        font.pixelSize: 11
        font.family: root.fontFamily !== "" ? root.fontFamily : Theme.fontFamily
    }

    Item {
        id: trackRefractSource
        x: -root._refractMargin
        y: -root._refractMargin
        width: root.width + 2 * root._refractMargin
        height: root.height + 2 * root._refractMargin
        visible: root._pressT > 0.01

        Rectangle {
            anchors.fill: parent
            color: root.baseColor
        }
        Rectangle {
            x: root._refractMargin + trackBar.x
            y: root._refractMargin + trackBar.y
            width: trackBar.width
            height: trackBar.height
            radius: trackBar.radius
            color: trackBar.color
        }
        Rectangle {
            x: root._refractMargin + fillBar.x
            y: root._refractMargin + fillBar.y
            width: fillBar.width
            height: fillBar.height
            radius: fillBar.radius
            color: fillBar.color
        }
    }

    ShaderEffectSource {
        id: trackSes
        sourceItem: root._pressT > 0.01 ? trackRefractSource : null
        hideSource: true
        live: true
        mipmap: true
        visible: false
    }

    readonly property real _speedAbs: Math.min(1, Math.abs(_velSpring))
    readonly property real _knobW: (16 * knobSize + 2 * _hoverT + 10 * pressGrow * _pressT) * (1 + 0.14 * _speedAbs)
    readonly property real _knobH: (12 * knobSize + 1.5 * _hoverT + 8 * pressGrow * _pressT) * (1 - 0.08 * _speedAbs)

    Item {
        id: knobWrap
        x: root.trackX + root.trackW * root._visualFrac - width / 2
        y: root.cy - height / 2
        width: root._knobW
        height: root._knobH
        rotation: Math.max(-8, Math.min(8, root._velSpring * 6))

        Rectangle {
            anchors.fill: parent
            radius: Math.min(width, height) * 0.42
            color: root.knobColor
            border.width: 0.75
            border.color: Qt.rgba(0, 0, 0, root.dark ? 0.25 : 0.14)
            opacity: 1 - root._pressT
            antialiasing: true
        }

        GlassKnob {
            anchors.fill: parent
            active: root._pressT > 0.01
            opacity: root._pressT
            src: trackSes
            srcSize: Qt.size(trackRefractSource.width, trackRefractSource.height)
            origin: Qt.point(knobWrap.x + root._refractMargin, knobWrap.y + root._refractMargin)
            baseColor: root.baseColor
            glass: root.glass
            shaderUrl: root.shaderUrl
            dark: root.dark
            cornerR: Math.min(width, height) * 0.42
            liquid: root.glassLiquid
            rim: root.glassRim * 0.25
            grain: root.glassGrain
            tint: root.glassTint
            borderTint: root.borderTint
            onFailed: root.glassFailed()
        }
    }

    FocusRing {
        target: root
        visible: root.ownFocusRing && root.activeFocus
        x: root.trackX - 7
        y: root.cy - 12
        width: root.trackW + 14
        height: 24
        radius: 12
        lineWidth: 2
        ringOpacity: 0.8
    }

    MouseArea {
        id: dragArea
        x: 0
        y: 0
        width: parent.width
        height: 22
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.PointingHandCursor

        property real lastX: 0
        property real lastT: 0

        function valueAtX(mx) {
            var f = Math.max(0, Math.min(1, (mx - root.trackX) / root.trackW));
            return root._clampAndRound(root.from + f * (root.to - root.from));
        }

        onPressed: function (mouse) {
            lastX = mouse.x;
            lastT = Date.now();
            root._velTarget = 0;
            root.dragValue = valueAtX(mouse.x);
            root.moved(root.dragValue);
        }

        onPositionChanged: function (mouse) {
            if (!pressed)
                return;
            var now = Date.now();
            var dt = Math.max(1, now - lastT);
            var vx = (mouse.x - lastX) / dt;
            lastX = mouse.x;
            lastT = now;
            root._velTarget = Math.max(-1.5, Math.min(1.5, vx));
            velDecayTimer.restart();

            var next = valueAtX(mouse.x);
            if (next !== root.dragValue) {
                root.dragValue = next;
                root.moved(next);
            }
        }

        onReleased: {
            velDecayTimer.stop();
            root._velTarget = 0;
            root.released();
        }

        onCanceled: {
            velDecayTimer.stop();
            root._velTarget = 0;
            root.released();
        }
    }
}
