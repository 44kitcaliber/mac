import QtQuick

Item {
    id: root

    property bool checked: false
    signal toggled(bool value)
    signal glassFailed()

    property color accentColor: "#30D158"
    property color offColor: Qt.rgba(1, 1, 1, 0.22)
    property color knobColor: "#DCDDDA"
    property color baseColor: "#2B2B2D"
    property bool dark: true
    property bool glass: false
    property url shaderUrl: Theme.glassShaderUrl
    property real glassLiquid: Theme.glassLiquid
    property real glassRim: Theme.glassRim
    property real glassGrain: Theme.glassGrain
    property real glassTint: Theme.glassTint
    property color borderTint: Theme.glassBorder
    property real knobAspect: 1.6
    property bool ownFocusRing: true

    implicitWidth: 46
    implicitHeight: 21
    opacity: enabled ? 1 : 0.45

    activeFocusOnTab: true
    Accessible.role: Accessible.CheckBox
    Accessible.name: "Toggle"
    Accessible.checkable: true
    Accessible.checked: checked
    Accessible.focusable: true
    Accessible.focused: activeFocus
    Accessible.onPressAction: flip()

    property bool _pending: false
    property bool _pendingValue: false
    property bool _pressed: false
    property bool _holdActive: false
    property bool _dragging: false
    property real _dragFrac: 0
    readonly property bool _targetOn: _pending ? _pendingValue : checked
    readonly property real _pad: 2
    readonly property real _knobH: Math.max(4, height - 2 * _pad)
    readonly property real _restW: Math.min(width - 2 * _pad, _knobH * knobAspect)
    readonly property real _travel: Math.max(0, width - 2 * _pad - _restW)
    readonly property real _refractMargin: 16

    property real _leftEdge: _dragging ? (_pad + _dragFrac * _travel) : (_pad + (_targetOn ? _travel : 0))
    property real _rightEdge: _dragging ? (_pad + _dragFrac * _travel + _restW) : (_pad + (_targetOn ? _travel : 0) + _restW)
    readonly property real _knobX: Math.min(_leftEdge, _rightEdge)
    readonly property real _knobW: Math.max(_knobH, Math.abs(_rightEdge - _leftEdge))

    Behavior on _leftEdge {
        enabled: !root._dragging
        NumberAnimation {
            duration: Theme.reduceMotion ? 0 : (root._targetOn ? 440 : 300)
            easing.type: Easing.OutBack
        }
    }

    Behavior on _rightEdge {
        enabled: !root._dragging
        NumberAnimation {
            duration: Theme.reduceMotion ? 0 : (root._targetOn ? 300 : 440)
            easing.type: Easing.OutBack
        }
    }

    property real _pressT: (_pressed || _holdActive) ? 1 : 0
    Behavior on _pressT {
        NumberAnimation {
            duration: Theme.reduceMotion ? 0 : 180
            easing.type: Easing.OutCubic
        }
    }

    onCheckedChanged: {
        _pending = false;
        refuseTimer.stop();
    }

    function commit(v) {
        var next = Boolean(v);
        if (next === checked) {
            _pending = false;
            refuseTimer.stop();
            return;
        }
        _pending = true;
        _pendingValue = next;
        refuseTimer.restart();
        toggled(next);
    }

    function flip() {
        commit(!checked);
    }

    Keys.onPressed: function (event) {
        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            flip();
            event.accepted = true;
        }
    }

    Timer {
        id: refuseTimer
        interval: 1200
        onTriggered: root._pending = false
    }

    Timer {
        id: holdTimer
        interval: 480
        onTriggered: root._holdActive = false
    }

    readonly property color _trackColor: (_dragging ? _dragFrac >= 0.5 : _targetOn) ? accentColor : offColor

    Rectangle {
        id: visibleTrack
        anchors.fill: parent
        radius: height / 2
        color: root._trackColor
        Behavior on color {
            ColorAnimation {
                duration: Theme.fast
            }
        }
    }

    // Hidden padded copy of the track so the glass knob refracts surrounding surface + track edges cleanly.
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
            x: root._refractMargin
            y: root._refractMargin
            width: root.width
            height: root.height
            radius: height / 2
            color: visibleTrack.color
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

    Item {
        id: knobWrap
        x: root._knobX - 4 * root._pressT
        y: root._pad - 3 * root._pressT
        width: root._knobW + 8 * root._pressT
        height: root._knobH + 6 * root._pressT

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: root.knobColor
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
            cornerR: height / 2
            liquid: root.glassLiquid
            rim: root.glassRim * 0.70
            grain: root.glassGrain
            tint: root.glassTint
            borderTint: root.borderTint
            onFailed: root.glassFailed()
        }
    }

    FocusRing {
        target: root
        visible: root.ownFocusRing && root.activeFocus
        margin: -3
        radius: root.height / 2 + 3
        lineWidth: 2
        ringOpacity: 0.8
    }

    MouseArea {
        anchors.fill: parent
        anchors.margins: -5
        preventStealing: true
        cursorShape: Qt.PointingHandCursor

        property real pressX: 0
        property real startFrac: 0
        property real lastX: 0
        property real lastT: 0
        property real vx: 0
        property bool moved: false

        onPressed: function (mouse) {
            holdTimer.stop();
            root._pressed = true;
            root._holdActive = true;
            pressX = mouse.x;
            lastX = mouse.x;
            lastT = Date.now();
            vx = 0;
            moved = false;
            startFrac = root._targetOn ? 1 : 0;
            root._dragFrac = startFrac;
        }

        onPositionChanged: function (mouse) {
            if (!pressed)
                return;
            var dx = mouse.x - pressX;
            if (!moved && Math.abs(dx) > 4) {
                moved = true;
                root._dragging = true;
            }
            if (root._dragging) {
                var now = Date.now();
                var dt = Math.max(1, now - lastT);
                vx = (mouse.x - lastX) / dt;
                lastX = mouse.x;
                lastT = now;
                var span = Math.max(1, root._travel);
                root._dragFrac = Math.max(0, Math.min(1, startFrac + dx / span));
            }
        }

        onReleased: function (mouse) {
            root._pressed = false;
            holdTimer.restart();
            if (root._dragging) {
                root._dragging = false;
                var next = Math.abs(vx) > 0.25 ? (vx > 0) : (root._dragFrac >= 0.5);
                if (next !== root.checked)
                    root.commit(next);
            } else {
                root.flip();
            }
        }

        onCanceled: {
            root._pressed = false;
            root._dragging = false;
            holdTimer.restart();
        }
    }
}
