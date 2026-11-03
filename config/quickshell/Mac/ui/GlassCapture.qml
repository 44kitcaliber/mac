import QtQuick
import Quickshell

Item {
    id: root

    property bool glassOn: true
    readonly property bool fx: Quickshell.env("LERP_GLASSFX") !== "0"
    readonly property bool _keepLast: Quickshell.env("LERP_KEEP") !== "0"

    property alias want: cap.want
    property bool wantLive: false
    property alias graceMs: cap.graceMs
    property int settleMs: 45
    readonly property bool settling: settleT.running
    readonly property bool armed: cap.armed && !settling
    readonly property bool hasContent: cap.hasContent === true
    readonly property var held: cap.held
    property color placeholder: "#1e1e20"
    property int fadeMs: 100

    property real _lastW: 0
    property real _lastH: 0
    property bool _hasEverHadContent: false
    property bool _firstFrameDone: false
    property bool _waitingReturn: false
    readonly property bool _fading: fadeAnim.running

    function snap() {
        cap.snap();
    }

    function heal() {
        cap.heal();
    }

    function nudge() {
        cap.kick();
    }

    function _startFade() {
        if (!fx || fadeMs <= 0) {
            fadeAnim.stop();
            cap.opacity = 1;
            _firstFrameDone = true;
            if (_keepLast && hasContent)
                lastFrame.scheduleUpdate();
            return;
        }
        fadeAnim.stop();
        // Keep opacity non-zero so Qt Quick continues updating the ScreencopyView texture.
        cap.opacity = 0.02;
        fadeAnim.start();
    }

    function _onResize() {
        if (width <= 0 || height <= 0)
            return;
        if (_lastW <= 0 || _lastH <= 0) {
            _lastW = width;
            _lastH = height;
            return;
        }
        if (width === _lastW && height === _lastH)
            return;
        _lastW = width;
        _lastH = height;
        if (_keepLast && hasContent && !_fading && !settling)
            lastFrame.scheduleUpdate();
        settleT.restart();
        if (_hasEverHadContent) {
            fadeAnim.stop();
            cap.opacity = 0.02;
        }
    }

    onWidthChanged: _onResize()
    onHeightChanged: _onResize()

    Rectangle {
        id: placeholderRect
        anchors.fill: parent
        z: -2
        color: root.placeholder
        visible: !root._firstFrameDone
    }

    ShaderEffectSource {
        id: lastFrame
        anchors.fill: parent
        z: -1
        sourceItem: cap
        live: false
        hideSource: false
        visible: root._keepLast && root._hasEverHadContent && root.held !== null
    }

    SafeCapture {
        id: cap
        anchors.fill: parent
        wantLive: root.wantLive && !root.settling
        hold: root.settling

        onHeldChanged: {
            if (held === null) {
                fadeAnim.stop();
                blinkT.stop();
                root._hasEverHadContent = false;
                root._firstFrameDone = false;
                root._waitingReturn = false;
                opacity = 1;
            }
        }

        onHasContentChanged: {
            if (hasContent === true) {
                blinkT.stop();
                const returning = !root._hasEverHadContent || root._waitingReturn;
                root._waitingReturn = false;
                root._hasEverHadContent = true;
                if (returning && !root.settling)
                    root._startFade();
                else if (!root.settling && !root._fading)
                    opacity = 1;
                return;
            }
            if (root._hasEverHadContent && !root.settling)
                blinkT.restart();
        }
    }

    NumberAnimation {
        id: fadeAnim
        target: cap
        property: "opacity"
        from: 0.02
        to: 1
        duration: root.fadeMs
        easing.type: Easing.OutCubic
        onFinished: {
            root._firstFrameDone = true;
            if (root._keepLast && root.hasContent)
                lastFrame.scheduleUpdate();
        }
    }

    Timer {
        id: settleT
        interval: root.settleMs
        onTriggered: {
            cap.heal();
            if (!cap.hasContent) {
                cap.kick();
                return;
            }
            root._startFade();
        }
    }

    Timer {
        id: blinkT
        interval: 50
        onTriggered: {
            if (!root.hasContent && root._hasEverHadContent) {
                root._waitingReturn = true;
                fadeAnim.stop();
                cap.opacity = 0.02;
            }
        }
    }

    Timer {
        id: keepT
        interval: 1000
        repeat: true
        running: root._keepLast && root.glassOn && root.hasContent && !root._fading && !root.settling
        onTriggered: {
            if (root._keepLast && root.hasContent && !root._fading)
                lastFrame.scheduleUpdate();
        }
    }
}
