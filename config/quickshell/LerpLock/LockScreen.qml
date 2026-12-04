// Per-monitor lock surface. The primary monitor shows the full layout (clock, Now Playing,
// avatar and password); secondary monitors show the wallpaper and clock and forward typing.
import QtQuick
import QtQuick.Effects
import QtMultimedia
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import "I18n.js" as I18n
import "LockLayout.js" as LockLayout

Item {
    id: ls
    required property var st            // shared lock state (shell.qml)
    property var appearance: null       // LockAppearance: shared variant id + Classic token pack
    property bool isPrimary: true
    property bool shown: false          // entrance animation done / running
    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")
    readonly property real u: LockLayout.uiScale(width, height, st.uiScaleAuto, st.uiScaleManual)
    readonly property real clockTopY: LockLayout.clockTopY(height, u)
    readonly property real loginBottomMargin: LockLayout.loginBottomMargin(height, u)
    readonly property real mediaGapTop: LockLayout.mediaGapTop(height, u)
    readonly property real mediaGapBottom: LockLayout.mediaGapBottom(height, u)
    readonly property real artGap: LockLayout.artGap(height, u)
    // UI font: the active variant pack's family (Classic: Open Runde, bundled in fonts/)
    readonly property string fam: ls.appearance && ls.appearance.fontFamily ? ls.appearance.fontFamily : "Open Runde"
    readonly property var lockChrome: ls.appearance ? ls.appearance.chrome : ({})
    readonly property bool leaving: st.unlocking

    component RepelAnim: NumberAnimation { duration: 650; easing.type: Easing.OutQuint }
    component RepelTranslate: Translate {
        required property real offset
        y: offset
        Behavior on y { enabled: !media.dragging; RepelAnim {} }
    }
    component RepelScale: Scale {
        required property real press
        property real xAmt: 0.06
        property real yAmt: 0.14
        xScale: 1 + xAmt * ls.squishK(press)
        yScale: 1 - yAmt * ls.squishK(press)
        Behavior on xScale { enabled: !media.dragging; RepelAnim {} }
        Behavior on yScale { enabled: !media.dragging; RepelAnim {} }
    }

    function readJson(file, fallback) {
        try { return file.loaded ? JSON.parse(file.text()) : fallback; }
        catch (e) { return fallback; }
    }

    focus: true

    // entrance: start once the wallpaper is decoded (or after a short timeout), so it never fades in from black
    Timer { id: showTimer; interval: 450; running: true; onTriggered: ls.shown = true }
    Connections {
        target: wall
        function onStatusChanged() { if (wall.status === Image.Ready || wall.status === Image.Error) ls.shown = true; }
    }

    // whole screen fades in over the (xray) desktop and back out on unlock
    opacity: shown && !leaving ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: ls.leaving ? 420 : 650; easing.type: Easing.OutQuint } }

    Rectangle { anchors.fill: parent; color: "#0b0b10" }

    Item {
        id: scene
        anchors.fill: parent
        Image {
            id: wall
            anchors.fill: parent
            source: ls.st.wallpaper !== "" ? "file://" + ls.st.wallpaper : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            smooth: true
            // Decode at physical display width (capped at 4K) so HiDPI wallpapers stay sharp.
            sourceSize.width: Math.max(1, Math.min(Math.round(ls.width * (Screen.devicePixelRatio || 1) * 1.09), 3840))
            // slow settle-in zoom, and a gentle zoom-out as the lock lifts
            scale: ls.leaving ? 1.06 : (ls.shown ? 1.0 : 1.09)
            Behavior on scale { NumberAnimation { duration: ls.leaving ? 520 : 650; easing.type: Easing.OutQuint } }
        }
        // animated wallpaper: the same video Lerp plays on the desktop, muted and looping
        Loader {
            id: wallVideo
            anchors.fill: wall
            scale: wall.scale
            active: ls.st.wallpaperVideo !== ""
            sourceComponent: Item {
                MediaPlayer {
                    source: "file://" + ls.st.wallpaperVideo
                    loops: MediaPlayer.Infinite
                    videoOutput: vo
                    Component.onCompleted: play()
                }
                VideoOutput { id: vo; anchors.fill: parent; fillMode: VideoOutput.PreserveAspectCrop }
            }
        }
        // the wallpaper softens (no darkening) while you are entering the password
        MultiEffect {
            source: wallVideo.active ? wallVideo : wall
            anchors.fill: wall
            scale: wall.scale
            blurEnabled: true
            blurMax: 48
            blur: ls.st.engaged ? 0.55 : 0.0
            opacity: ls.st.engaged ? 1 : 0
            visible: opacity > 0.002
            Behavior on blur { NumberAnimation { duration: 650; easing.type: Easing.OutQuint } }
            Behavior on opacity { NumberAnimation { duration: 650; easing.type: Easing.OutQuint } }
        }
        // Blurred, slightly darkened album backdrop in expanded artwork mode (part of scene so glass refracts it).
        Item {
            id: artBg
            anchors.fill: parent
            opacity: ls.st.artBg ? ls.clamp01(ls.artT) : 0
            visible: opacity > 0.003
            Rectangle { anchors.fill: parent; color: "#0c0c10" }

            // old and new album, each blurred; the new one fades in over the old one during a hand-over
            Repeater {
                model: 2
                delegate: MultiEffect {
                    required property int index
                    readonly property Item img: index === 0 ? ls.coverOld : ls.coverNew
                    anchors.fill: parent
                    scale: 1.25                            // pushes the blur's soft edges off-screen
                    source: img
                    autoPaddingEnabled: false
                    blurEnabled: true; blurMax: 64; blur: 1.0
                    saturation: 0.25
                    brightness: -0.16
                    // new: fades in with the hand-over; old: only there while it's being covered
                    opacity: index === 1 ? ls.bgProg : (ls.bgProg < 1 ? 1 : 0)
                    visible: img.status === Image.Ready && opacity > 0.003
                    z: index
                }
            }
        }
        // top/bottom vignette for contrast behind white text
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.22) }
                GradientStop { position: 0.35; color: Qt.rgba(0, 0, 0, 0.0) }
                GradientStop { position: 0.72; color: Qt.rgba(0, 0, 0, 0.0) }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.30) }
            }
        }
    }

    // shared, pre-blurred copy of the scene that every glass slab (and the clock) refracts
    ShaderEffectSource {
        id: sceneTex
        sourceItem: scene
        // with a video wallpaper the scene changes every frame: refresh the glass copy at 12 fps instead
        live: !wallVideo.active
        visible: false
        textureSize: Qt.size(Math.max(1, Math.round(ls.width / 2)), Math.max(1, Math.round(ls.height / 2)))
    }
    Timer {
        interval: 83; repeat: true
        running: wallVideo.active && ls.shown && !ls.leaving
        onTriggered: {
            sceneTex.scheduleUpdate();
            glassTex.scheduleUpdate();
        }
    }
    MultiEffect {
        id: sceneBlurFx
        source: sceneTex
        width: sceneTex.textureSize.width; height: sceneTex.textureSize.height
        blurEnabled: true
        blurMax: 32
        blur: 0.35
        autoPaddingEnabled: false
        visible: false
    }
    ShaderEffectSource {
        id: glassTex
        sourceItem: sceneBlurFx
        live: !wallVideo.active
        mipmap: true
        visible: false
        onLiveChanged: if (!live) scheduleUpdate()
        Component.onCompleted: if (!live) scheduleUpdate()
    }

    // Status row (top right)
    Row {
        visible: ls.isPrimary
        anchors.top: parent.top; anchors.right: parent.right
        anchors.topMargin: 14 * ls.u; anchors.rightMargin: 22 * ls.u
        spacing: 12 * ls.u
        opacity: ls.shown && !ls.leaving ? 0.95 : 0
        Behavior on opacity { NumberAnimation { duration: 650; easing.type: Easing.OutQuint } }

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: ls.st.ethernet && ls.st.wifiLevel <= 0
            width: 18 * ls.u; height: 18 * ls.u
            kind: "ethernet"
            color: "white"
        }
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: ls.st.wifiLevel > 0 || (ls.st.wifiLevel === 0 && !ls.st.ethernet)
            width: 18 * ls.u; height: 18 * ls.u
            kind: "wifi"; level: Math.max(0, ls.st.wifiLevel); flag: ls.st.wifiLevel === 0
            color: "white"
        }
        Row {
            visible: UPower.displayDevice && UPower.displayDevice.isPresent
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6 * ls.u
            readonly property real pct: {
                var d = UPower.displayDevice;
                if (!d) return 0;
                return Math.round(d.percentage <= 1.0 ? d.percentage * 100 : d.percentage);
            }
            readonly property bool charging: UPower.displayDevice
                && (UPower.displayDevice.state === UPowerDeviceState.Charging || UPower.displayDevice.state === UPowerDeviceState.FullyCharged)
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: parent.pct + "%"
                color: "white"; font.family: ls.fam; font.pixelSize: 13 * ls.u; font.weight: Font.Medium
            }
            Item {
                anchors.verticalCenter: parent.verticalCenter
                width: 27 * ls.u; height: 13 * ls.u
                Rectangle {
                    id: batBody
                    width: parent.width - 3 * ls.u; height: parent.height
                    radius: 4 * ls.u
                    color: "transparent"
                    border.width: Math.max(1, 1.2 * ls.u); border.color: Qt.rgba(1, 1, 1, 0.55)
                    Rectangle {
                        x: 2 * ls.u; y: 2 * ls.u
                        height: parent.height - 4 * ls.u
                        width: Math.max(2 * ls.u, (parent.width - 4 * ls.u) * parent.parent.parent.pct / 100)
                        radius: 2 * ls.u
                        color: parent.parent.parent.charging ? "#34c759" : (parent.parent.parent.pct <= 20 ? "#ff453a" : "white")
                    }
                }
                Rectangle {
                    x: batBody.width + 1 * ls.u; anchors.verticalCenter: batBody.verticalCenter
                    width: 1.6 * ls.u; height: 4.5 * ls.u; radius: Math.max(1, ls.u)
                    color: Qt.rgba(1, 1, 1, 0.55)
                }
            }
        }
    }

    // Notifications and live clock activity (top right, under status).
    // Notification bodies stay redacted while locked; clicking one focuses and pulses the password pill.
    FileView {
        id: notifFile
        path: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/lerp/lock-notifs.json"
        watchChanges: true; printErrors: false
        onFileChanged: reload()
    }
    readonly property var lockNotifs: ls.readJson(notifFile, [])
    // the cards live in a keyed ListModel updated in place: clearing one doesn't rebuild (and re-fade) the others
    ListModel { id: lnModel }
    onLockNotifsChanged: {
        var want = lockNotifs.slice(0, 4), i, j, k;
        for (i = lnModel.count - 1; i >= 0; i--) {
            var keep = false;
            for (j = 0; j < want.length; j++) if (want[j].id === lnModel.get(i).nid) keep = true;
            if (!keep) lnModel.remove(i);
        }
        for (i = 0; i < want.length; i++) {
            var at = -1;
            for (k = 0; k < lnModel.count; k++) if (lnModel.get(k).nid === want[i].id) { at = k; break; }
            var row = { nid: want[i].id, app: want[i].app || "", icon: want[i].icon || "", time: want[i].time || 0 };
            if (at < 0) lnModel.insert(i, row);
            else if (at !== i) lnModel.move(at, i, 1);
        }
    }
    // Clock app state: a running timer / stopwatch, or an alarm ringing
    FileView {
        id: clockFile
        path: ls.configHome + "/lerp/clock.json"
        watchChanges: true; printErrors: false
        onFileChanged: reload()
    }
    readonly property var clockSt: ls.readJson(clockFile, null)
    property real nowMs: Date.now()
    Timer { interval: 250; repeat: true; running: ls.liveKind !== ""; onTriggered: ls.nowMs = Date.now() }
    readonly property string liveKind: !clockSt ? "" : (clockSt.ringing ? "ring" : ((clockSt.timer && clockSt.timer.state && clockSt.timer.state !== "idle") ? "timer"
                                       : ((clockSt.sw && (clockSt.sw.running || clockSt.sw.acc > 0)) ? "sw" : "")))
    function pad2(n) { return (n < 10 ? "0" : "") + n; }
    function fmtDur(ms) { var s = Math.ceil(ms / 1000), h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60); return (h > 0 ? h + ":" + pad2(m) : pad2(m)) + ":" + pad2(s % 60); }
    function notifAge(t) {
        var d = Math.floor((nowMs2 - t) / 60000);
        if (d < 1) return I18n.tr("now");
        if (d < 60) return d + I18n.tr("m ago");
        var dt = new Date(t);
        return ls.st.use24h ? pad2(dt.getHours()) + ":" + pad2(dt.getMinutes()) : Qt.formatTime(dt, "h:mm AP");
    }
    property real nowMs2: Date.now()
    Timer { interval: 30000; repeat: true; running: ls.lockNotifs.length > 0; onTriggered: ls.nowMs2 = Date.now() }
    function askPassword() { ls.forceActiveFocus(); ls.st.poke(); pwPulse.restart(); }

    Column {
        id: rightCol
        visible: ls.isPrimary
        anchors.right: parent.right; anchors.rightMargin: 18 * ls.u
        readonly property bool collidesClock: LockLayout.rightColCollidesClock(ls.width, clock.width, width, ls.u)
        readonly property bool collidesMediaTop: collidesClock && ls.hasMedia && ls.st.mediaSlot === "top"
            && (media.x + media.width + 12 * ls.u) > (ls.width - width - 18 * ls.u)
        y: collidesMediaTop
            ? (media.slotTop + media.height + 14 * ls.u)
            : (collidesClock ? (ls.clockTopY + clock.height + 16 * ls.u) : 48 * ls.u)
        width: LockLayout.rightColWidth(ls.width, ls.u)
        spacing: 8 * ls.u
        // cards below a cleared one glide up into its place
        move: Transition { NumberAnimation { properties: "y"; duration: 420; easing.type: Easing.OutQuint } }
        opacity: ls.shown && !ls.leaving ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 650; easing.type: Easing.OutQuint } }

        // live activity
        Item {
            id: liveCard
            width: parent.width
            readonly property bool on: ls.liveKind !== ""
            height: on ? (ls.liveKind === "ring" ? 110 : 76) * ls.u : 0
            opacity: on ? 1 : 0
            visible: opacity > 0.01
            Behavior on height { NumberAnimation { duration: 420; easing.type: Easing.OutQuint } }
            Behavior on opacity { NumberAnimation { duration: 320 } }
            clip: true
            Glass { anchors.fill: parent; src: glassTex; frame: ls; cornerR: 22 * ls.u; thickness: 20; uiScale: ls.u; tint: 0.42; shadowAmt: 0.35 }
            readonly property var tm: ls.clockSt ? ls.clockSt.timer : null
            readonly property real remain: !tm ? 0 : (tm.state === "running" ? Math.max(0, tm.endAt - ls.nowMs) : tm.left)
            readonly property real swMs: (ls.clockSt && ls.clockSt.sw) ? ls.clockSt.sw.acc + (ls.clockSt.sw.running ? ls.nowMs - ls.clockSt.sw.startAt : 0) : 0
            // timer ring / stopwatch glyph
            Canvas {
                id: liveRing
                x: 16 * ls.u; y: 14 * ls.u
                width: 48 * ls.u; height: width
                property real f: ls.liveKind === "timer" && liveCard.tm && liveCard.tm.total > 0 ? liveCard.remain / liveCard.tm.total : 1
                onFChanged: requestPaint()
                onPaint: {
                    var c = getContext("2d"); c.reset();
                    var lw = 4.5 * ls.u, r = width / 2 - lw / 2;
                    c.lineWidth = lw; c.lineCap = "round";
                    c.strokeStyle = Qt.rgba(1, 1, 1, 0.22); c.beginPath(); c.arc(width / 2, height / 2, r, 0, Math.PI * 2); c.stroke();
                    c.strokeStyle = "#FF9F0A"; c.beginPath(); c.arc(width / 2, height / 2, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.max(0.0001, f)); c.stroke();
                }
                ClockGlyph { anchors.centerIn: parent; visible: ls.liveKind === "sw" || ls.liveKind === "ring"; kind: ls.liveKind === "sw" ? "stopwatch" : "alarm"; color: "white"; width: 22 * ls.u; height: width }
            }
            Column {
                x: 78 * ls.u; y: 14 * ls.u
                width: parent.width - x - 16 * ls.u
                Text {
                    text: ls.liveKind === "timer" && liveCard.tm ? (liveCard.tm.label || I18n.tr("Timer")) + (liveCard.tm.state === "paused" ? I18n.tr(" · Paused") : "")
                        : (ls.liveKind === "sw" ? I18n.tr("Stopwatch") : (ls.liveKind === "ring" && ls.clockSt.ringing ? (ls.clockSt.ringing.kind === "timer" ? I18n.tr("Timer") : I18n.tr("Alarm")) : ""))
                    color: "#FF9F0A"; font.family: ls.fam; font.pixelSize: 13 * ls.u; font.weight: Font.DemiBold
                }
                Text {
                    text: ls.liveKind === "timer" && liveCard.tm ? ls.fmtDur(liveCard.remain)
                        : (ls.liveKind === "sw" ? ls.fmtDur(liveCard.swMs)
                        : (ls.liveKind === "ring" && ls.clockSt.ringing ? (ls.clockSt.ringing.kind === "timer" ? I18n.tr("Done") : ls.clockSt.ringing.time) : ""))
                    color: "white"; font.family: ls.fam; font.pixelSize: 30 * ls.u; font.weight: Font.Medium
                    font.features: { "tnum": 1 }
                }
            }
            // ringing: Stop / Snooze right here (Lerp does the stopping)
            Row {
                visible: ls.liveKind === "ring"
                x: 16 * ls.u; anchors.bottom: parent.bottom; anchors.bottomMargin: 12 * ls.u
                spacing: 8 * ls.u
                Repeater {
                    model: ls.liveKind === "ring" ? (ls.clockSt.ringing.kind === "timer" ? ["Stop"] : ["Snooze", "Stop"]) : []
                    delegate: Rectangle {
                        required property string modelData
                        width: (liveCard.width - 40 * ls.u) / (ls.clockSt.ringing.kind === "timer" ? 1 : 2); height: 30 * ls.u; radius: height / 2
                        color: modelData === "Stop" ? "#FF9F0A" : Qt.rgba(1, 1, 1, ringBtn.pressed ? 0.32 : 0.2)
                        Text { anchors.centerIn: parent; text: I18n.tr(parent.modelData); color: parent.modelData === "Stop" ? "black" : "white"; font.family: ls.fam; font.pixelSize: 13 * ls.u; font.weight: Font.DemiBold }
                        MouseArea { id: ringBtn; anchors.fill: parent; onClicked: Quickshell.execDetached(["qs", "-c", "Lerp", "ipc", "call", "clock", parent.modelData === "Stop" ? "stop" : "snooze"]) }
                    }
                }
            }
        }

        // notifications (newest first; past four they stack)
        Repeater {
            model: lnModel
            delegate: Item {
                id: nc
                required property int nid
                required property string app
                required property string icon
                required property real time
                width: rightCol.width
                // a swiped card folds its slot away so the ones below glide up
                height: (gone ? 0 : 62 * ls.u)
                Behavior on height { NumberAnimation { duration: 380; easing.type: Easing.OutQuint } }
                property real appear: 0
                Component.onCompleted: appearAnim.start()
                NumberAnimation { id: appearAnim; target: nc; property: "appear"; from: 0; to: 1; duration: 560; easing.type: Easing.OutQuint }
                // swipe sideways to clear: the card follows the pointer and fades with distance; past a third of its
                // width (or flicked) it flies off and Lerp dismisses it, otherwise it springs back
                property real dragX: 0
                property bool gone: false
                readonly property real far: Math.min(1, Math.abs(dragX) / (width * 0.75))
                opacity: appear * (1 - far)
                transform: Translate { x: (1 - nc.appear) * 40 * ls.u + nc.dragX }
                NumberAnimation { id: snapBack; target: nc; property: "dragX"; to: 0; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
                SequentialAnimation {
                    id: flyOff
                    property real to: 0
                    NumberAnimation { target: nc; property: "dragX"; to: flyOff.to; duration: 260; easing.type: Easing.OutCubic }
                    ScriptAction { script: { nc.gone = true; Quickshell.execDetached(["qs", "-c", "Lerp", "ipc", "call", "notifications", "dismiss", String(nc.nid)]); } }
                }

                Glass { anchors.fill: parent; src: glassTex; frame: ls; cornerR: 20 * ls.u; thickness: 20; uiScale: ls.u; tint: 0.40; shadowAmt: 0.3 }
                Rectangle { anchors.fill: parent; radius: 20 * ls.u; color: "white"; opacity: ncMa.pressed ? 0.12 : (ncMa.containsMouse ? 0.06 : 0); Behavior on opacity { NumberAnimation { duration: 140 } } }
                Image {
                    x: 14 * ls.u; anchors.verticalCenter: parent.verticalCenter
                    width: 34 * ls.u; height: width
                    // apps without an icon (Lerp's own, notify-send…) get the system notifications icon
                    source: nc.icon && status !== Image.Error ? nc.icon : "image://icon/preferences-system-notifications"
                    sourceSize: Qt.size(96, 96)
                    smooth: true; mipmap: true
                }
                Column {
                    x: 60 * ls.u; anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - x - 70 * ls.u
                    Text { width: parent.width; elide: Text.ElideRight; text: nc.app; color: "white"; font.family: ls.fam; font.pixelSize: 14 * ls.u; font.weight: Font.DemiBold }
                    Text { text: I18n.tr("Notification"); color: Qt.rgba(1, 1, 1, 0.72); font.family: ls.fam; font.pixelSize: 13 * ls.u }
                }
                Text {
                    anchors.right: parent.right; anchors.rightMargin: 14 * ls.u; y: 13 * ls.u
                    text: ls.notifAge(nc.time); color: Qt.rgba(1, 1, 1, 0.6); font.family: ls.fam; font.pixelSize: 12 * ls.u
                }
                // one MouseArea for tap AND swipe: it keeps the pointer for the whole drag (preventStealing), and the card
                // is only cleared when the button is actually released — an interrupted drag springs back
                MouseArea {
                    id: ncMa
                    anchors.fill: parent
                    hoverEnabled: true
                    preventStealing: true
                    cursorShape: dragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                    // screen coordinates: the card itself moves under the pointer
                    property real pressSX: 0
                    property real startDX: 0
                    property real lastSX: 0
                    property real lastT: 0
                    property real vx: 0
                    property bool dragging: false
                    function sx(mouse) { return ncMa.mapToItem(ls, mouse.x, mouse.y).x; }
                    onPressed: mouse => { snapBack.stop(); pressSX = sx(mouse); lastSX = pressSX; startDX = nc.dragX; lastT = Date.now(); vx = 0; dragging = false; }
                    onPositionChanged: mouse => {
                        if (!pressed) return;
                        var x = sx(mouse);
                        if (!dragging && Math.abs(x - pressSX) > 6 * ls.u) { dragging = true; ls.st.poke(); }
                        if (!dragging) return;
                        nc.dragX = startDX + (x - pressSX);
                        var t = Date.now(), dt = Math.max(1, t - lastT);
                        vx = 0.7 * vx + 0.3 * ((x - lastSX) / dt * 1000);
                        lastSX = x; lastT = t;
                    }
                    onReleased: {
                        if (!dragging) return;
                        dragging = false;
                        if (Math.abs(nc.dragX) > nc.width / 3 || Math.abs(vx) > 900 * ls.u) {
                            var dir = (Math.abs(vx) > 900 * ls.u ? vx : nc.dragX) > 0 ? 1 : -1;
                            flyOff.to = dir * (nc.width + 60 * ls.u); flyOff.restart();
                        } else snapBack.restart();
                    }
                    onCanceled: { dragging = false; snapBack.restart(); }
                    onClicked: if (Math.abs(nc.dragX) < 2) ls.askPassword()
                }
            }
        }
        // "+N more": the rest, stacked under the last card
        Item {
            visible: ls.lockNotifs.length > 4
            width: parent.width; height: 26 * ls.u
            Text {
                anchors.horizontalCenter: parent.horizontalCenter; anchors.verticalCenter: parent.verticalCenter
                text: I18n.moreNotifications(ls.lockNotifs.length - 4)
                color: Qt.rgba(1, 1, 1, 0.75); font.family: ls.fam; font.pixelSize: 12 * ls.u; font.weight: Font.Medium
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ls.askPassword() }
        }
    }

    // Clock
    Item {
        id: clock
        anchors.horizontalCenter: parent.horizontalCenter
        y: ls.shown && !ls.leaving ? ls.clockTopY : Math.round(ls.clockTopY * 0.48)
        width: Math.max(dateTxt.implicitWidth, timeItem.width)
        // repel: the bubble pressing up into the clock pushes it up and squashes it against the top
        transform: [
            RepelTranslate { offset: -ls.pressTop * 0.45 },
            RepelScale { origin.x: clock.width / 2; origin.y: 0; press: ls.pressTop }
        ]
        height: dateTxt.implicitHeight + timeItem.y - dateTxt.height + timeItem.height
        opacity: ls.shown && !ls.leaving ? 1 : 0
        Behavior on y { NumberAnimation { duration: ls.leaving ? 420 : 650; easing.type: Easing.OutQuint } }
        Behavior on opacity { NumberAnimation { duration: ls.leaving ? 300 : 650; easing.type: Easing.OutQuint } }

        MorphText {
            id: dateTxt
            horizontalAlignment: Text.AlignHCenter
            renderType: Text.NativeRendering
            anchors.horizontalCenter: parent.horizontalCenter
            text: I18n.locale().toString(ls.st.now, ls.ckShortDate ? I18n.tr("ddd MMM d") : I18n.tr("dddd, MMMM d"))
            color: Qt.rgba(1, 1, 1, 0.92)
            font.family: ls.ckFont === "serif" && ls.ckFontOk ? "Noto Serif Display" : ls.fam
            font.pixelSize: (ls.ckShortDate ? 23 : 25) * ls.u; font.weight: Font.DemiBold
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 0.6; shadowOpacity: 0.25; shadowVerticalOffset: 1 }
        }

        // big translucent glass clock: the text is a mask, glasstext.frag refracts the wallpaper through it
        Item {
            id: timeItem
            anchors.top: dateTxt.bottom
            anchors.topMargin: -14 * ls.u
            anchors.horizontalCenter: parent.horizontalCenter
            width: timeTxt.implicitWidth + 40 * ls.u
            height: timeTxt.implicitHeight
            // room captured around the digits: the morph scales / realigns a little past the text box, and the glass
            // refracts past its edges — without it the clock got cropped mid-animation
            readonly property real mp: Math.max(48 * ls.u, ls.clockPx * 0.5)
            // the digits morph into each new minute (fade + slight scale) …
            MorphText {
                id: timeTxt
                anchors.centerIn: parent
                horizontalAlignment: Text.AlignHCenter
                duration: 560
                useBlur: false              // no effect INSIDE the glass's hidden source (that made the clock vanish)
                animateWidth: false         // box snaps to the new width; the digits stay centred through the morph
                stretch: false
                scaleIn: 1.03; scaleOut: 0.97
                // 12- or 24-hour without AM/PM (Qt's "h" requires AP for 12-hour, so compute the hour here)
                text: ls.st.use24h ? Qt.formatTime(ls.st.now, I18n.tr("H:mm")) : ((ls.st.now.getHours() % 12) || 12) + Qt.formatTime(ls.st.now, ":mm")
                color: "white"
                font.family: ls.ckFamily; font.pixelSize: ls.clockPx; font.weight: Font.Bold
                font.variableAxes: ({ "wght": ls.clockWght })
                font.letterSpacing: (ls.ckWeight < 330 ? 0 : -1.5) * ls.u
                renderType: Text.QtRendering
                visible: false
            }
            ShaderEffectSource {
                id: timeMaskRaw
                sourceItem: timeTxt; hideSource: true; visible: false; smooth: true
                sourceRect: Qt.rect(-timeItem.mp, -timeItem.mp, timeTxt.width + 2 * timeItem.mp, timeTxt.height + 2 * timeItem.mp)
            }
            // … and the glass digits go soft and come back into focus while that happens (blur + morph)
            MultiEffect {
                id: timeMaskFx
                width: timeMaskRaw.sourceRect.width; height: timeMaskRaw.sourceRect.height
                source: timeMaskRaw
                blurEnabled: true; blurMax: 48; blur: timeTxt.morphBlur
                autoPaddingEnabled: false
                visible: false
            }
            ShaderEffectSource { id: timeMask; sourceItem: timeMaskFx; visible: false; smooth: true }
            // a LIGHTLY blurred copy of the digits: only used to find the thin glass rim along the edges
            MultiEffect {
                id: timeHeightFx
                width: timeMaskFx.width; height: timeMaskFx.height
                source: timeMask
                // the rim is a fixed share of the digit size (thin weights get a finer one)
                blurEnabled: true; blurMax: 16
                blur: Math.max(0.12, Math.min(0.6, ls.clockPx * (ls.ckWeight < 330 ? 0.02 : 0.04) / 16))
                autoPaddingEnabled: false
                visible: false
            }
            ShaderEffectSource { id: timeHeight; sourceItem: timeHeightFx; visible: false; smooth: true }
            // soft shadow under the glass digits so they lift off light wallpapers too
            MultiEffect {
                x: timeTxt.x - timeItem.mp; y: timeTxt.y - timeItem.mp + 8 * ls.u
                width: timeMaskFx.width; height: timeMaskFx.height
                source: timeMask
                blurEnabled: true; blurMax: 64; blur: 1.0
                colorization: 1.0; colorizationColor: "black"; brightness: -1.0
                opacity: ls.ckGlass ? 0.22 : 0.12
                Behavior on opacity { NumberAnimation { duration: 500 } }
            }
            ShaderEffect {
                id: timeGlass
                x: timeTxt.x - timeItem.mp; y: timeTxt.y - timeItem.mp
                width: timeMaskFx.width; height: timeMaskFx.height
                fragmentShader: Qt.resolvedUrl("glasstext.frag.qsb")
                // where the glass really is on screen (follows the clock's animations)
                readonly property point fp: { ls.clockPx; clock.y; clock.x; timeItem.x; timeTxt.x; timeTxt.width; return timeGlass.mapToItem(ls, 0, 0); }
                property variant src: glassTex
                property variant mask: timeMask
                property variant hmap: timeHeight
                property vector2d itemSize: Qt.vector2d(width, height)
                property vector2d srcSize: Qt.vector2d(ls.width, ls.height)
                property vector2d srcOffset: Qt.vector2d(fp.x, fp.y)
                // Clock materials (Settings -> Lock Screen -> Clock): Solid = vibrancy, Glass = Liquid Glass
                property real mode: ls.ckGlass ? 1 : 0
                property real intensity: ls.ckGlass ? ls.ckIntensity : 0.55 + 0.4 * ls.ckIntensity
                property real refract: (6 + 4 * (1 - ls.ckIntensity)) * ls.u
                property real bevel: 4.5
                property color tint: ls.ckTint
                property vector2d lightDir: Qt.vector2d(ls.lightX, ls.lightY)
                Behavior on mode { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
                Behavior on intensity { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
                Behavior on tint { ColorAnimation { duration: 500 } }
                onStatusChanged: if (status === ShaderEffect.Error) console.log("[lock] clock shader:", log)
            }
            // fallback when the shader is missing
            Text {
                visible: timeGlass.status === ShaderEffect.Error
                anchors.fill: timeTxt
                text: timeTxt.text; font: timeTxt.font
                horizontalAlignment: Text.AlignHCenter
                color: Qt.rgba(1, 1, 1, 0.85)
            }
        }
    }

    // Cover hand-over: two picture slots; a new cover loads into the back slot and burns over to it (burn.frag).
    readonly property string coverUrl: media.pl && media.pl.trackArtUrl ? media.pl.trackArtUrl : ""
    property int coverIdx: 0
    property real coverProg: 1
    property real coverSeed: 0
    property bool coverPending: false
    onCoverUrlChanged: {
        if (coverUrl === "" || !ls.isPrimary) return;
        var cur = coverIdx === 0 ? coverA : coverB;
        if (cur.source.toString() === coverUrl) return;
        if (cur.source.toString() === "") { cur.source = coverUrl; return; }     // first cover: just show it
        (coverIdx === 0 ? coverB : coverA).source = coverUrl;
        coverPending = true;
        coverWait.restart();
        coverTry();
    }
    function coverTry() {
        if (!coverPending) return;
        var t = coverIdx === 0 ? coverB : coverA;
        if (t.status === Image.Loading && coverWait.running) return;
        coverPending = false;
        coverWait.stop();
        coverIdx = 1 - coverIdx;
        coverSeed = Math.random();
        coverAnim.restart();
        bgAnim.restart();
    }
    Timer { id: coverWait; interval: 1500; onTriggered: ls.coverTry() }
    NumberAnimation { id: coverAnim; target: ls; property: "coverProg"; from: 0; to: 1; duration: 1100; easing.type: Easing.InOutCubic }
    // the blurred album background: its own, quicker hand-over (0.65 s ease-out)
    property real bgProg: 1
    NumberAnimation { id: bgAnim; target: ls; property: "bgProg"; from: 0; to: 1; duration: 650; easing.type: Easing.OutCubic }
    Image { id: coverA; visible: false; width: 600; height: 600; fillMode: Image.PreserveAspectCrop; asynchronous: true; mipmap: true; sourceSize: Qt.size(600, 600); onStatusChanged: ls.coverTry() }
    Image { id: coverB; visible: false; width: 600; height: 600; fillMode: Image.PreserveAspectCrop; asynchronous: true; mipmap: true; sourceSize: Qt.size(600, 600); onStatusChanged: ls.coverTry() }
    readonly property Item coverNew: coverIdx === 0 ? coverA : coverB
    readonly property Item coverOld: coverIdx === 0 ? coverB : coverA

    // Now Playing
    readonly property var player: {
        var ps = Mpris.players.values, best = null;
        for (var i = 0; i < ps.length; i++) {
            if (ps[i].isPlaying) return ps[i];
            if (!best && ps[i].trackTitle) best = ps[i];
        }
        return best;
    }
    readonly property bool hasMedia: player !== null && player !== undefined && (player.trackTitle || "") !== ""
    // Expanded artwork mode (tap the cover to expand it above the bubble); npMode: "" | "art"
    readonly property bool artMode: ls.st.npMode === "art" && hasMedia && isPrimary && !leaving
    // 0 -> 1 spring; the cover, the bubble and the clock follow it, so they move as one
    property real artT: artMode ? 1 : 0
    Behavior on artT { NumberAnimation { id: artAnim; duration: 650; easing.type: Easing.OutQuint } }
    readonly property bool npAnimating: artAnim.running
    function clamp01(v) { return Math.max(0, Math.min(1, v)); }
    // how much the clock gives way (follows the cover ease-out)
    readonly property real squash: artT
    // clock style (Settings -> Lock Screen -> Clock)
    //   font: rounded (default; Nunito, falls back to the pack font) | serif (Noto Serif Display) | inter (pack font)
    //   material: solid (vibrancy) | glass (Liquid Glass)
    readonly property var ckCfg: ls.st.clockCfg || ({})
    // presentation defaults come from the active variant pack (Classic today);
    // explicit Settings values still win over the pack.
    readonly property string ckPackFont: ["rounded", "serif", "inter"].indexOf(ls.lockChrome.lockClockFont) >= 0 ? ls.lockChrome.lockClockFont : "rounded"
    readonly property string ckFont: ["rounded", "serif", "inter"].indexOf(ckCfg.f) >= 0 ? ckCfg.f : ckPackFont
    readonly property bool ckFontOk: {
        var want = ckFont === "serif" ? "Noto Serif Display" : (ckFont === "inter" ? ls.fam : "Nunito");
        return Qt.fontFamilies().indexOf(want) >= 0;
    }
    readonly property string ckFamily: !ckFontOk ? ls.fam
        : (ckFont === "serif" ? "Noto Serif Display" : (ckFont === "inter" ? ls.fam : "Nunito"))
    readonly property int ckWeight: (typeof ckCfg.w === "number" && ckCfg.w >= 100 && ckCfg.w <= 1000) ? ckCfg.w : 680
    // material: "solid" (vibrancy) | "glass" (Liquid Glass); older settings: liquid -> clear glass, frosted -> frosted glass
    readonly property bool ckGlass: ckCfg.m ? ckCfg.m !== "solid" : ls.lockChrome.lockClockMaterial !== "solid"
    readonly property real ckIntensity: typeof ckCfg.i === "number" ? ls.clamp01(ckCfg.i)
                                       : (ckCfg.m === "liquid" ? 0.12 : (ckCfg.m === "solid" ? 0.8 : 0.6))
    readonly property color ckTint: (typeof ckCfg.c === "string" && ckCfg.c !== "") ? ckCfg.c : (ls.lockChrome.lockClockTint || "#FFFFFF")
    // glass specular light follows the pointer and rests at the top-left
    property real lightX: -0.6
    property real lightY: -0.8
    Behavior on lightX { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
    Behavior on lightY { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
    HoverHandler {
        id: lightHover
        enabled: ls.ckGlass && ls.isPrimary
        property double lastLightMs: 0
        onPointChanged: {
            if (!hovered) return;
            var now = Date.now();
            if (now - lastLightMs < 80) return;
            lastLightMs = now;
            var c = clock.mapToItem(ls, clock.width / 2, clock.height / 2);
            var dx = c.x - point.position.x, dy = c.y - point.position.y;
            var l = Math.sqrt(dx * dx + dy * dy) || 1;
            // never straight from below: the glass reads best lit from above
            ls.lightX = -dx / l; ls.lightY = Math.min(-0.25, -dy / l);
        }
    }
    readonly property bool ckShortDate: ckCfg.d === "short"
    // size per font (shrinks together when the enlarged cover needs room)
    readonly property real ckBase: (ckFont === "serif" ? 168 : (ckFont === "rounded" ? 176 : 172))
                                   * (ckWeight < 330 ? 1.12 : 1.0)
    readonly property real ckBasePx: LockLayout.clockBasePx(ls.width, ls.height, ls.u, ls.ckBase)
    readonly property real clockPx: ckBasePx * (1 - 0.46 * squash)
    readonly property real clockWght: Math.max(100, Math.min(1000, ckWeight - 80 * squash * (ckWeight / 680)))
    // vertical room above the bubble for the enlarged cover
    readonly property real panelRoom: Math.max(0, artT) * (media.bigArt + ls.artGap)
    // how far the dragged bubble is pressed past its top / bottom spot (px), 0 when not dragging
    readonly property real pressTop: media.dragging ? Math.max(0, media.slotTop - (media.base + media.dragOff)) : 0
    readonly property real pressBottom: media.dragging ? Math.max(0, (media.base + media.dragOff) - media.slotBottom) : 0
    function squishK(px) { return Math.min(1, px / (70 * u)); }

    Item {
        id: media
        visible: ls.isPrimary && opacity > 0.002
        readonly property bool expanded: ls.artMode
        readonly property real bigArt: LockLayout.bigArtSize(
            ls.height, ls.u, width, ls.clockTopY, dateTxt.implicitHeight,
            ls.ckBasePx * 0.54, login.height, ls.loginBottomMargin, 138 * ls.u)
        width: LockLayout.mediaWidth(ls.width, ls.u)
        height: (150 * ls.u) + ((138 * ls.u) - (150 * ls.u)) * ls.artT
        x: (ls.width - width) / 2
        readonly property bool on: ls.shown && !ls.leaving && ls.hasMedia
        onOnChanged: if (!on) ls.st.npMode = ""
        // two fixed spots: under the clock, or just above the password field. Drag the card between them.
        // with the cover floating, the top spot leaves room for it between the clock and the bubble
        // computed from where the clock and the login column END UP, not where they are mid-animation
        readonly property real rawSlotTop: ls.clockTopY + clock.height + ls.mediaGapTop + ls.panelRoom
        readonly property real rawSlotBottom: ls.height - login.height - ls.loginBottomMargin - height - ls.mediaGapBottom
        readonly property real slotTop: rawSlotTop <= rawSlotBottom ? rawSlotTop : (rawSlotTop + rawSlotBottom) / 2
        readonly property real slotBottom: rawSlotTop <= rawSlotBottom ? rawSlotBottom : (rawSlotTop + rawSlotBottom) / 2
        readonly property real base: ls.st.mediaSlot === "bottom" ? slotBottom : slotTop
        property real dragOff: 0
        property bool settling: false
        readonly property bool dragging: mediaDrag.active
        y: base + dragOff
        // y only animates for real moves (cover expanding, slot changes), never while the lock appears
        property bool settled: false
        Timer { running: ls.shown; interval: 900; onTriggered: media.settled = true }
        opacity: on ? 1 : 0
        scale: !on ? 0.94 : (dragging ? 1.04 : 1)
        // the bubble squashes too where it presses into the clock / the login
        transform: RepelScale {
            origin.x: media.width / 2; origin.y: ls.pressTop > 0 ? 0 : media.height
            press: Math.max(ls.pressTop, ls.pressBottom)
            xAmt: 0.05; yAmt: 0.10
        }
        z: dragging ? 10 : 0
        Behavior on y { enabled: media.settled && !media.dragging && !media.settling && !ls.npAnimating; NumberAnimation { duration: 650; easing.type: Easing.OutQuint } }

        DragHandler {
            id: mediaDrag
            target: null
            xAxis.enabled: false
            cursorShape: Qt.ClosedHandCursor
            onTranslationChanged: {
                if (!active) return;
                // follow the pointer, with rubber-banding past the two spots
                var lo = media.slotTop - media.base, hi = media.slotBottom - media.base, t = translation.y;
                if (t < lo) t = lo - Math.sqrt((lo - t) * ls.u) * 7;
                else if (t > hi) t = hi + Math.sqrt((t - hi) * ls.u) * 7;
                media.dragOff = t;
            }
            onActiveChanged: {
                ls.st.poke();
                if (active) { settleAnim.stop(); return; }
                // snap to the nearer spot and remember it
                var cur = media.base + media.dragOff;
                var slot = Math.abs(cur - media.slotBottom) < Math.abs(cur - media.slotTop) ? "bottom" : "top";
                media.settling = true;
                var newBase = slot === "bottom" ? media.slotBottom : media.slotTop;
                media.dragOff = cur - newBase;
                ls.st.setMediaSlot(slot);
                settleAnim.restart();
            }
        }
        NumberAnimation {
            id: settleAnim
            target: media; property: "dragOff"; to: 0
            duration: 650; easing.type: Easing.OutQuint
            onFinished: media.settling = false
        }
        Behavior on opacity { NumberAnimation { duration: 500; easing.type: Easing.OutQuint } }
        Behavior on scale { NumberAnimation { duration: 650; easing.type: Easing.OutQuint } }

        // keep the latest track info while fading out, so the card doesn't go blank mid-animation
        property var pl: null
        Connections { target: ls; function onPlayerChanged() { if (ls.player) media.pl = ls.player; } }
        Component.onCompleted: pl = ls.player

        Glass {
            anchors.fill: parent
            src: glassTex; frame: ls
            cornerR: 28 * ls.u; thickness: 26; uiScale: ls.u; tint: 0.48; shadowAmt: 0.55
        }
        HoverHandler { id: mediaHover }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 6 * ls.u
            width: 34 * ls.u; height: 4 * ls.u; radius: height / 2
            color: "white"
            opacity: media.dragging ? 0.7 : (mediaHover.hovered ? 0.35 : 0)
            Behavior on opacity { NumberAnimation { duration: 220 } }
        }

        // cover art
        Item {
            id: art
            // the cover leaves the glass bubble: it is drawn on the screen itself, above the bubble
            parent: ls
            z: media.z + 1
            visible: media.visible
            opacity: media.opacity
            readonly property real r: (11 * ls.u) + ((28 * ls.u) - (11 * ls.u)) * ls.artT
            readonly property real bigArtX: media.x + (media.width - media.bigArt) / 2
            x: (media.x + 16 * ls.u) + (bigArtX - (media.x + 16 * ls.u)) * ls.artT
            y: (media.y + 16 * ls.u) + ((media.y - media.bigArt - ls.artGap) - (media.y + 16 * ls.u)) * ls.artT
            width: (58 * ls.u) + ((media.bigArt) - (58 * ls.u)) * ls.artT
            height: width
            RectangularShadow {
                anchors.fill: parent
                radius: art.r
                blur: 40 * ls.u; spread: 0
                offset.y: 14 * ls.u
                color: Qt.rgba(0, 0, 0, 0.55)
                opacity: ls.clamp01(ls.artT)
            }
            Rectangle { anchors.fill: parent; radius: art.r; color: Qt.rgba(1, 1, 1, 0.12) }
            TapHandler {
                // cover tap: bubble ↔ big cover
                onTapped: {
                    ls.st.npMode = ls.st.npMode === "art" ? "" : "art";
                    ls.st.poke();
                }
            }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            Glyph {
                visible: artImg.status !== Image.Ready
                anchors.centerIn: parent; width: 24 * ls.u; height: 24 * ls.u
                kind: "note"; color: Qt.rgba(1, 1, 1, 0.6)
            }
            ShaderEffectSource { id: covOldSrc; sourceItem: ls.coverOld; visible: false; smooth: true; mipmap: true }
            ShaderEffectSource { id: covNewSrc; sourceItem: ls.coverNew; visible: false; smooth: true; mipmap: true }
            ShaderEffect {
                id: artImg
                anchors.fill: parent
                readonly property int status: ls.coverNew.status
                visible: ls.coverUrl !== ""
                opacity: ls.coverNew.status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 400; easing.type: Easing.OutQuint } }
                fragmentShader: Qt.resolvedUrl("burn.frag.qsb")
                property variant oldTex: covOldSrc
                property variant newTex: covNewSrc
                property real progress: ls.coverProg
                property vector2d itemSize: Qt.vector2d(width, height)
                property real radius: art.r
                property real seed: ls.coverSeed
            }
            Rectangle {
                anchors.fill: parent; radius: art.r; color: "transparent"
                border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.14)
            }
        }

        Column {
            id: txtCol
            x: (87 * ls.u) + ((18 * ls.u) - (87 * ls.u)) * ls.artT
            y: (16 * ls.u + (58 * ls.u - height) / 2) + ((16 * ls.u) - (16 * ls.u + (58 * ls.u - height) / 2)) * ls.artT
            width: media.width - x - 18 * ls.u
            spacing: 2 * ls.u
            MorphText {
                width: parent.width; elide: Text.ElideRight
                text: media.pl ? (media.pl.trackTitle || "") : ""
                horizontalAlignment: media.expanded ? Text.AlignHCenter : Text.AlignLeft
                color: "white"; font.family: ls.fam; font.pixelSize: 15 * ls.u; font.weight: Font.DemiBold; animateWidth: false
            }
            MorphText {
                width: parent.width; elide: Text.ElideRight
                text: media.pl ? (media.pl.trackArtist || media.pl.identity || "") : ""
                horizontalAlignment: media.expanded ? Text.AlignHCenter : Text.AlignLeft
                color: Qt.rgba(1, 1, 1, 0.66); font.family: ls.fam; font.pixelSize: 13 * ls.u; animateWidth: false
            }
        }

        // scrubber
        Item {
            id: scrub
            x: 18 * ls.u; width: parent.width - 36 * ls.u
            y: (88 * ls.u) + ((txtCol.y + txtCol.height + 10 * ls.u) - (88 * ls.u)) * ls.artT
            height: 16 * ls.u
            readonly property real len: media.pl && media.pl.lengthSupported ? media.pl.length : 0
            property real pos: 0
            readonly property real frac: len > 0 ? ls.clamp01(pos / len) : 0
            function fmt(s) { s = Math.max(0, Math.floor(s)); var m = Math.floor(s / 60), r = s % 60; return m + ":" + (r < 10 ? "0" : "") + r; }
            Timer {
                interval: 500; repeat: true; triggeredOnStart: true
                running: media.visible && media.pl !== null
                onTriggered: {
                    if (!media.pl) return;
                    if (media.pl.positionSupported) {
                        media.pl.positionChanged(); scrub.pos = media.pl.position;
                    }
                }
            }
            Text {
                id: tL
                anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
                text: scrub.fmt(scrub.pos)
                color: Qt.rgba(1, 1, 1, 0.6); font.family: ls.fam; font.pixelSize: 11 * ls.u; font.features: { "tnum": 1 }
            }
            Text {
                id: tR
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                text: scrub.len > 0 ? "-" + scrub.fmt(scrub.len - scrub.pos) : "--:--"
                color: Qt.rgba(1, 1, 1, 0.6); font.family: ls.fam; font.pixelSize: 11 * ls.u; font.features: { "tnum": 1 }
            }
            Item {
                id: bar
                anchors.left: tL.right; anchors.right: tR.left
                anchors.leftMargin: 10 * ls.u; anchors.rightMargin: 10 * ls.u
                anchors.verticalCenter: parent.verticalCenter
                height: (barMa.containsMouse || barMa.pressed ? 8 : 5) * ls.u
                Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutQuint } }
                Rectangle { anchors.fill: parent; radius: height / 2; color: Qt.rgba(1, 1, 1, 0.22) }
                Rectangle {
                    height: parent.height; radius: height / 2
                    width: Math.max(height, parent.width * scrub.frac)
                    color: Qt.rgba(1, 1, 1, 0.88)
                    Behavior on width { NumberAnimation { duration: 480; easing.type: Easing.Linear } }
                }
                MouseArea {
                    id: barMa
                    anchors.fill: parent; anchors.margins: -8 * ls.u
                    hoverEnabled: true
                    enabled: media.pl !== null && media.pl.canSeek && scrub.len > 0
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: mouse => {
                        var f = ls.clamp01((mouse.x - 8 * ls.u) / bar.width);
                        media.pl.position = f * scrub.len;
                        scrub.pos = f * scrub.len;
                    }
                }
            }
        }

        // transport controls
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: scrub.y + scrub.height + 6 * ls.u
            spacing: 26 * ls.u
            Repeater {
                model: ["prev", "play", "next"]
                delegate: Item {
                    id: tb
                    required property string modelData
                    readonly property bool big: modelData === "play"
                    width: (big ? 38 : 32) * ls.u; height: 34 * ls.u
                    readonly property bool can: media.pl !== null && (modelData === "prev" ? media.pl.canGoPrevious
                                                : modelData === "next" ? media.pl.canGoNext : media.pl.canTogglePlaying)
                    opacity: can ? 1 : 0.35
                    // glass halo on hover
                    Rectangle {
                        anchors.centerIn: parent
                        width: 40 * ls.u; height: width; radius: width / 2
                        color: Qt.rgba(1, 1, 1, tma.pressed ? 0.20 : 0.12)
                        opacity: tma.containsMouse ? 1 : 0
                        scale: tma.containsMouse ? 1 : 0.6
                        Behavior on opacity { NumberAnimation { duration: 180 } }
                        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutQuint } }
                    }
                    MorphGlyph {
                        anchors.centerIn: parent
                        width: (tb.big ? 26 : 22) * ls.u; height: width
                        kind: tb.modelData === "play" ? (media.pl && media.pl.isPlaying ? "pause" : "play") : tb.modelData
                        color: "white"
                        scale: tma.pressed ? 0.84 : 1
                        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutQuint } }
                    }
                    MouseArea {
                        id: tma
                        anchors.fill: parent; anchors.margins: -4 * ls.u
                        hoverEnabled: true
                        enabled: tb.can
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (tb.modelData === "prev") media.pl.previous();
                            else if (tb.modelData === "next") media.pl.next();
                            else media.pl.togglePlaying();
                        }
                    }
                }
            }
        }
    }

    // User + password (bottom)
    Column {
        id: login
        visible: ls.isPrimary
        // repel: the bubble pressing down into the avatar / password pushes them down and squashes them
        transform: [
            RepelTranslate { offset: ls.pressBottom * 0.45 },
            RepelScale { origin.x: login.width / 2; origin.y: login.height; press: ls.pressBottom }
        ]
        anchors.horizontalCenter: parent.horizontalCenter
        y: ls.height - height - (ls.shown && !ls.leaving ? ls.loginBottomMargin : Math.round(ls.loginBottomMargin * 0.4))
        opacity: ls.shown && !ls.leaving ? 1 : 0
        spacing: 10 * ls.u
        Behavior on y { NumberAnimation { duration: ls.leaving ? 380 : 650; easing.type: Easing.OutQuint } }
        Behavior on opacity { NumberAnimation { duration: ls.leaving ? 260 : 650; easing.type: Easing.OutQuint } }

        // avatar
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 70 * ls.u; height: width
            scale: ls.st.engaged ? 1.0 : 0.94
            Behavior on scale { NumberAnimation { duration: 650; easing.type: Easing.OutQuint } }
            Rectangle {
                anchors.fill: parent; radius: width / 2
                color: Qt.rgba(1, 1, 1, 0.16)
                Text {
                    anchors.centerIn: parent
                    visible: avatarImg.status !== Image.Ready
                    text: (ls.st.userName || "?").charAt(0).toUpperCase()
                    color: "white"; font.family: ls.fam; font.pixelSize: 30 * ls.u; font.weight: Font.DemiBold
                }
            }
            Item {
                id: avMask
                anchors.fill: parent; visible: false
                layer.enabled: true; layer.smooth: true
                Rectangle { anchors.fill: parent; radius: width / 2; color: "black" }
            }
            Image {
                id: avatarImg
                anchors.fill: parent
                source: ls.st.avatar !== "" ? "file://" + ls.st.avatar : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true; smooth: true; mipmap: true
                sourceSize: Qt.size(256, 256)
                layer.enabled: true; layer.smooth: true
                layer.effect: MultiEffect { maskEnabled: true; maskSource: avMask; maskThresholdMin: 0.5; maskSpreadAtMin: 1.0 }
            }
            Rectangle {
                anchors.fill: parent; radius: width / 2; color: "transparent"
                border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.22)
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: ls.st.userName
            color: "white"; font.family: ls.fam; font.pixelSize: 15 * ls.u; font.weight: Font.DemiBold
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 0.5; shadowOpacity: 0.3; shadowVerticalOffset: 1 }
        }

        // password pill
        Item {
            id: pwBox
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min((ls.st.pass.length > 0 || ls.st.engaged ? 236 : 210) * ls.u, Math.max(160 * ls.u, ls.width - 32 * ls.u))
            height: 36 * ls.u
            Behavior on width { NumberAnimation { duration: 450; easing.type: Easing.OutQuint } }
            // pressed: Liquid Glass "squish" (a bit wider, a bit flatter); it stays squished while you hold
            readonly property bool pressed: pwMa.pressed || ls.enterHeld
            transform: [
                Translate { id: shakeT; x: 0 },
                Scale {
                    origin.x: pwBox.width / 2; origin.y: pwBox.height / 2
                    xScale: pwBox.pressed ? 1.045 : 1.0
                    yScale: pwBox.pressed ? 0.86 : 1.0
                    Behavior on xScale { NumberAnimation { duration: pwBox.pressed ? 140 : 420; easing.type: Easing.OutQuint } }
                    Behavior on yScale { NumberAnimation { duration: pwBox.pressed ? 140 : 420; easing.type: Easing.OutQuint } }
                }
            ]

            SequentialAnimation {
                id: shake
                NumberAnimation { target: shakeT; property: "x"; to: -16 * ls.u; duration: 55; easing.type: Easing.OutQuint }
                NumberAnimation { target: shakeT; property: "x"; to: 14 * ls.u; duration: 80; easing.type: Easing.InOutQuad }
                NumberAnimation { target: shakeT; property: "x"; to: -10 * ls.u; duration: 75; easing.type: Easing.InOutQuad }
                NumberAnimation { target: shakeT; property: "x"; to: 7 * ls.u; duration: 70; easing.type: Easing.InOutQuad }
                NumberAnimation { target: shakeT; property: "x"; to: -3 * ls.u; duration: 65; easing.type: Easing.InOutQuad }
                NumberAnimation { target: shakeT; property: "x"; to: 0; duration: 90; easing.type: Easing.OutQuint }
            }
            Connections { target: ls.st; function onFailsChanged() { if (ls.st.fails > 0) shake.restart(); } }

            Item {
                id: pwGlow
                anchors.fill: parent
                opacity: 0
                RectangularShadow { anchors.fill: parent; radius: height / 2; blur: 26 * ls.u; spread: 2 * ls.u; color: Qt.rgba(1, 1, 1, 0.55) }
            }
            SequentialAnimation {
                id: pwPulse
                NumberAnimation { target: pwGlow; property: "opacity"; to: 1; duration: 280; easing.type: Easing.OutCubic }
                PauseAnimation { duration: 220 }
                NumberAnimation { target: pwGlow; property: "opacity"; to: 0; duration: 500; easing.type: Easing.InOutCubic }
            }
            Glass {
                anchors.fill: parent
                src: glassTex; frame: ls
                cornerR: height / 2; thickness: 18; uiScale: ls.u; tint: 0.50; shadowAmt: 0.4
            }
            Rectangle {
                anchors.fill: parent; radius: height / 2; color: "transparent"
                border.width: 1.5; border.color: "white"
                opacity: pwGlow.opacity * 0.9
            }
            // hover / press: contour glow along the pill, brighter while held
            MouseArea {
                id: pwMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.IBeamCursor
                onPressed: { ls.forceActiveFocus(); ls.st.poke(); }
            }
            ContourGlow {
                cornerR: pwBox.height / 2
                pad: 14 * ls.u
                hovered: pwMa.containsMouse || pwBox.pressed
                boost: pwBox.pressed ? 1.6 : 1.0
                at: pwMa.containsMouse ? Qt.point(pwMa.mouseX, pwMa.mouseY) : Qt.point(pwBox.width / 2, 0)
                glowColor: "white"
            }

            Text {
                anchors.left: parent.left; anchors.leftMargin: 16 * ls.u
                anchors.verticalCenter: parent.verticalCenter
                text: I18n.tr("Enter Password")
                color: Qt.rgba(1, 1, 1, 0.62)
                font.family: ls.fam; font.pixelSize: 14 * ls.u
                opacity: ls.st.pass.length === 0 ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 140 } }
            }

            // password dots: one entry per character, so only the dot you just typed animates in (and only the one you
            // deleted animates out) — the row slides over smoothly as it grows / shrinks; the rest never move or blink
            ListModel { id: dotModel }
            function syncDots() {
                var want = ls.st.pass.length, alive = 0, i;
                for (i = 0; i < dotModel.count; i++) if (!dotModel.get(i).dying) alive++;
                while (alive < want) { dotModel.append({ dying: false }); alive++; }
                for (i = dotModel.count - 1; i >= 0 && alive > want; i--)
                    if (!dotModel.get(i).dying) { dotModel.setProperty(i, "dying", true); alive--; }
            }
            Connections { target: ls.st; function onPassChanged() { pwBox.syncDots(); } }
            Item {
                anchors.left: parent.left; anchors.leftMargin: 16 * ls.u
                anchors.right: ls.st.capsLock ? capsIcon.left : goBtn.left; anchors.rightMargin: 8 * ls.u
                anchors.verticalCenter: parent.verticalCenter
                height: 12 * ls.u
                clip: true
                Row {
                    id: dotRow
                    anchors.verticalCenter: parent.verticalCenter
                    x: Math.min(0, parent.width - width)          // long passwords: the newest dots stay in view
                    Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                    Repeater {
                        model: dotModel
                        delegate: Item {
                            id: dotCell
                            required property bool dying
                            readonly property real step: 12 * ls.u
                            property real grow: 0
                            width: step * grow; height: 12 * ls.u
                            Component.onCompleted: grow = 1
                            onDyingChanged: if (dying) { grow = 0; dotGone.start(); }
                            Behavior on grow { NumberAnimation { duration: dotCell.dying ? 200 : 240; easing.type: Easing.OutCubic } }
                            Rectangle {
                                x: 2.5 * ls.u; anchors.verticalCenter: parent.verticalCenter
                                width: 7 * ls.u; height: width; radius: width / 2
                                color: "white"
                                opacity: dotCell.grow
                                scale: 0.35 + 0.65 * dotCell.grow
                            }
                            Timer { id: dotGone; interval: 230; onTriggered: { for (var i = dotModel.count - 1; i >= 0; i--) if (dotModel.get(i).dying) { dotModel.remove(i); break; } } }
                        }
                    }
                }
            }

            // Caps Lock indicator inside the password field, left of the submit button
            Item {
                id: capsIcon
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: goBtn.on ? goBtn.left : parent.right
                anchors.rightMargin: goBtn.on ? 6 * ls.u : 12 * ls.u
                width: 18 * ls.u; height: width
                opacity: ls.st.capsLock ? 0.9 : 0
                scale: ls.st.capsLock ? 1 : 0.5
                Behavior on opacity { NumberAnimation { duration: 180 } }
                Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }
                Canvas {
                    anchors.fill: parent
                    onWidthChanged: requestPaint()
                    onPaint: {
                        var c = getContext("2d"); c.reset();
                        var s = width / 18;
                        c.scale(s, s);
                        c.strokeStyle = "white"; c.fillStyle = "white";
                        c.lineWidth = 1.5; c.lineJoin = "round"; c.lineCap = "round";
                        // arrow outline: point at the top, shoulders, stem
                        c.beginPath();
                        c.moveTo(9, 2.2); c.lineTo(15.6, 9.2); c.lineTo(12, 9.2); c.lineTo(12, 12.4);
                        c.lineTo(6, 12.4); c.lineTo(6, 9.2); c.lineTo(2.4, 9.2); c.closePath();
                        c.stroke();
                        // bar under it
                        c.beginPath(); c.moveTo(6, 15.4); c.lineTo(12, 15.4); c.stroke();
                    }
                }
            }

            // arrow / spinner on the right
            Item {
                id: goBtn
                anchors.right: parent.right; anchors.rightMargin: 6 * ls.u
                anchors.verticalCenter: parent.verticalCenter
                width: 24 * ls.u; height: width
                readonly property bool on: ls.st.pass.length > 0 || ls.st.busy
                opacity: on ? 1 : 0
                scale: on ? 1 : 0.4
                Behavior on opacity { NumberAnimation { duration: 200 } }
                Behavior on scale { NumberAnimation { duration: 340; easing.type: Easing.OutQuint } }
                Rectangle {
                    anchors.fill: parent; radius: width / 2
                    color: Qt.rgba(1, 1, 1, goMa.pressed ? 0.42 : 0.26)
                    visible: !ls.st.busy
                }
                Canvas {
                    id: arrow
                    anchors.fill: parent
                    visible: !ls.st.busy
                    onPaint: {
                        var c = getContext("2d"); c.reset();
                        var w = width;
                        c.strokeStyle = "white"; c.lineWidth = Math.max(1.6, w * 0.085); c.lineCap = "round"; c.lineJoin = "round";
                        c.beginPath(); c.moveTo(w * 0.28, w * 0.5); c.lineTo(w * 0.72, w * 0.5); c.stroke();
                        c.beginPath(); c.moveTo(w * 0.53, w * 0.31); c.lineTo(w * 0.72, w * 0.5); c.lineTo(w * 0.53, w * 0.69); c.stroke();
                    }
                    onWidthChanged: requestPaint()
                }
                // spinner while PAM is checking
                Canvas {
                    anchors.fill: parent
                    visible: ls.st.busy
                    onPaint: {
                        var c = getContext("2d"); c.reset();
                        var w = width;
                        c.strokeStyle = "white"; c.lineWidth = Math.max(1.6, w * 0.09); c.lineCap = "round";
                        c.beginPath(); c.arc(w / 2, w / 2, w * 0.36, 0, Math.PI * 1.4); c.stroke();
                    }
                    onWidthChanged: requestPaint()
                    RotationAnimator on rotation { from: 0; to: 360; duration: 800; loops: Animation.Infinite; running: ls.st.busy }
                }
                MouseArea {
                    id: goMa
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ls.st.submit()
                }
            }
        }

        // hint / error line (blur-morphs between "Enter your password…" and "Incorrect password")
        MorphText {
            horizontalAlignment: Text.AlignHCenter
            anchors.horizontalCenter: parent.horizontalCenter
            text: ls.st.message !== "" ? ls.st.message : I18n.tr("Enter your password to unlock")
            color: ls.st.message !== "" ? Qt.rgba(1, 0.78, 0.76, 0.95) : Qt.rgba(1, 1, 1, 0.55)
            font.family: ls.fam; font.pixelSize: 12 * ls.u
            opacity: ls.st.engaged || ls.st.message !== "" ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 300 } }
        }
    }

    // Input: every monitor accepts keyboard input into shared state.
    Timer { id: capsSoon; interval: 60; onTriggered: ls.st.checkCaps() }
    property bool enterHeld: false
    Keys.onReleased: event => { if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { if (!event.isAutoRepeat) ls.enterHeld = false; } }
    Keys.onPressed: event => {
        ls.st.poke();
        if (event.key === Qt.Key_CapsLock) capsSoon.restart();
        if (ls.st.busy || ls.st.unlocking) { event.accepted = true; return; }
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            ls.enterHeld = true;
            if (event.isAutoRepeat) { event.accepted = true; return; }   // holding Enter keeps the squish, submits once
            ls.st.submit();
        } else if (event.key === Qt.Key_Escape) {
            ls.st.pass = "";
        } else if (event.key === Qt.Key_Backspace) {
            if (event.modifiers & Qt.ControlModifier) ls.st.pass = "";
            else ls.st.pass = ls.st.pass.slice(0, -1);
        } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_U) {
            ls.st.pass = "";
        } else if (event.text !== "" && event.text.charCodeAt(0) >= 32 && !(event.modifiers & Qt.ControlModifier)) {
            ls.st.pass += event.text;
            ls.st.message = "";
        }
        event.accepted = true;
    }

    MouseArea {
        anchors.fill: parent
        z: -1
        hoverEnabled: true
        property point last: Qt.point(-1, -1)
        onPositionChanged: mouse => {
            // ignore the synthetic move a new surface gets on map
            if (last.x >= 0 && (Math.abs(mouse.x - last.x) > 2 || Math.abs(mouse.y - last.y) > 2)) ls.st.poke();
            last = Qt.point(mouse.x, mouse.y);
        }
        onClicked: { ls.forceActiveFocus(); ls.st.poke(); }
    }
}
