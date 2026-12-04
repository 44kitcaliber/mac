import QtQuick
import QtQuick.Effects
import QtMultimedia
import Quickshell
import Quickshell.Services.UPower
import "I18n.js" as I18n

Item {
    id: gs

    required property var st
    property bool isPrimary: true
    property bool preview: false
    property string clockOverride: ""
    signal requestPrimary()
    signal requestPreviewQuit()

    property bool shown: false
    property bool enterHeld: false
    property string openMenu: ""      // "" | "kb" | "a11y" | "power" | "session"
    property bool showPassword: false
    property string activeField: st.customUserMode ? "username" : "password"

    readonly property real u: {
        var w = width > 0 ? width : 1920;
        var h = height > 0 ? height : 1080;
        return Math.max(0.7, Math.min(1.0, Math.min(w / 1024, h / 600)));
    }
    readonly property real ts: st.largeText ? 1.20 : 1.0
    readonly property real clockTopY: Math.round(Math.max(42 * u, Math.min(124 * u, (height > 0 ? height : 1080) * 0.075)))
    readonly property real baseLoginBottom: Math.round(Math.max(24 * u, Math.min(64 * u, (height > 0 ? height : 1080) * 0.05)))
    readonly property real loginBottomMargin: st.oskOpen ? (baseLoginBottom + oskPanel.height + 16 * u) : baseLoginBottom
    readonly property string fam: "Open Runde"
    readonly property bool leaving: st.leaving
    readonly property bool animOn: !st.reduceMotion
    readonly property int animBase: animOn ? 560 : 1
    readonly property int animFast: animOn ? 220 : 1

    readonly property bool dark: st.darkMode
    readonly property bool hc: st.highContrast
    readonly property color pillInk: hc ? (dark ? "#ffffff" : "#000000") : (dark ? "#ffffff" : "#14161c")
    readonly property color pillMuted: hc
        ? (dark ? Qt.rgba(1, 1, 1, 0.80) : Qt.rgba(0, 0, 0, 0.76))
        : (dark ? Qt.rgba(1, 1, 1, 0.62) : Qt.rgba(0.08, 0.09, 0.12, 0.56))
    readonly property color capsTint: dark ? "#ffd60a" : "#b25000"

    readonly property var ck: st.clockCfg || ({})
    readonly property real clockPx: Math.max(56 * u, Math.min((ck.size ? ck.size : 138) * u, (height > 0 ? height : 1080) * 0.175, (width > 0 ? width : 1920) * 0.26))
    readonly property bool ckGlass: ck.material !== "solid" && !st.highContrast
    readonly property real ckIntensity: ck.intensity !== undefined ? ck.intensity : 0.72
    readonly property bool ckShortDate: ck.shortDate !== false

    readonly property string shortKb: st.kbShortCode || ""
    readonly property bool revealPassword: st.echoInput || showPassword

    function toggleMenu(name) {
        openMenu = (openMenu === name) ? "" : name;
        if (openMenu !== "power") st.pendingPowerAction = "";
    }

    function submitAuth() {
        showPassword = false;
        st.submit();
    }

    function typeIntoActive(ch) {
        if (st.busy || leaving) return;
        st.poke();
        if (st.customUserMode && activeField === "username")
            st.setCustomUsername(st.customUsername + ch);
        else
            st.input += ch;
    }

    function backspaceActive(clearAll) {
        if (st.busy || leaving) return;
        st.poke();
        if (st.customUserMode && activeField === "username")
            st.setCustomUsername(clearAll ? "" : st.customUsername.slice(0, -1));
        else
            st.input = clearAll ? "" : st.input.slice(0, -1);
    }

    focus: isPrimary

    Connections {
        target: gs.st
        function onCustomUserModeChanged() {
            gs.activeField = gs.st.customUserMode ? "username" : "password";
            gs.showPassword = false;
        }
        function onActiveUsernameChanged() {
            gs.showPassword = false;
        }
        function onInputChanged() {
            if (gs.st.input.length === 0) gs.showPassword = false;
        }
        function onFailureCountChanged() {
            gs.showPassword = false;
            if (gs.st.failureCount > 0 && gs.animOn) shakeAnim.restart();
        }
    }

    Timer {
        id: showTimer
        interval: 350
        running: true
        onTriggered: gs.shown = true
    }

    Connections {
        target: wall
        function onStatusChanged() {
            if (wall.status === Image.Ready || wall.status === Image.Error) gs.shown = true;
        }
    }

    opacity: shown && !leaving ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: gs.leaving ? 280 : gs.animBase; easing.type: Easing.OutQuint } }

    Rectangle {
        anchors.fill: parent
        color: gs.dark ? "#0b0c12" : "#cfdbe8"
    }

    Item {
        id: scene
        anchors.fill: parent

        Rectangle {
            anchors.fill: parent
            visible: wall.status !== Image.Ready && !wallVideo.active
            gradient: Gradient {
                GradientStop { position: 0.0; color: gs.dark ? "#161b2c" : "#648fc4" }
                GradientStop { position: 0.5; color: gs.dark ? "#1e2033" : "#8eb1d8" }
                GradientStop { position: 1.0; color: gs.dark ? "#0d1018" : "#4a6c96" }
            }
        }

        Image {
            id: wall
            anchors.fill: parent
            source: gs.st.wallpaper !== "" ? "file://" + gs.st.wallpaper : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            smooth: true
            sourceSize.width: Math.max(1, Math.min(Math.round(gs.width * (Screen.devicePixelRatio || 1) * 1.09), 3840))
            scale: gs.leaving ? 1.05 : (gs.shown ? 1.0 : 1.06)
            Behavior on scale { NumberAnimation { duration: gs.animBase; easing.type: Easing.OutQuint } }
        }

        Loader {
            id: wallVideo
            anchors.fill: wall
            scale: wall.scale
            active: gs.st.wallpaperVideo !== "" && !gs.st.reduceMotion
            sourceComponent: Item {
                MediaPlayer {
                    source: "file://" + gs.st.wallpaperVideo
                    loops: MediaPlayer.Infinite
                    videoOutput: vo
                    Component.onCompleted: play()
                }
                VideoOutput {
                    id: vo
                    anchors.fill: parent
                    fillMode: VideoOutput.PreserveAspectCrop
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, gs.hc ? 0.52 : (gs.dark ? 0.24 : 0.14)) }
                GradientStop { position: 0.24; color: Qt.rgba(0, 0, 0, 0.0) }
                GradientStop { position: 0.78; color: Qt.rgba(0, 0, 0, 0.0) }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, gs.hc ? 0.60 : (gs.dark ? 0.30 : 0.18)) }
            }
        }
    }

    ShaderEffectSource {
        id: sceneTex
        sourceItem: scene
        live: !wallVideo.active
        visible: false
        textureSize: Qt.size(Math.max(1, Math.round(gs.width / 2)), Math.max(1, Math.round(gs.height / 2)))
    }

    // Video wallpapers skip live FBO updates to cap GPU work at ~12 fps.
    Timer {
        interval: 83
        repeat: true
        running: wallVideo.active && gs.shown && !gs.leaving
        onTriggered: sceneTex.scheduleUpdate()
    }

    MultiEffect {
        id: sceneBlurFx
        source: sceneTex
        width: sceneTex.textureSize.width
        height: sceneTex.textureSize.height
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
    }

    Item {
        visible: gs.isPrimary && gs.preview
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.leftMargin: 18 * gs.u
        anchors.topMargin: 12 * gs.u
        width: prevLbl.implicitWidth + 18 * gs.u
        height: 24 * gs.u * gs.ts
        z: 10

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: Qt.rgba(0, 0, 0, prevMa.containsMouse ? 0.55 : 0.35)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.24)
        }
        Text {
            id: prevLbl
            anchors.centerIn: parent
            text: "Preview · Esc / Ctrl+Q"
            color: Qt.rgba(1, 1, 1, 0.92)
            font.family: gs.fam
            font.pixelSize: 11.5 * gs.u * gs.ts
            font.weight: Font.Medium
        }
        MouseArea {
            id: prevMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: gs.requestPreviewQuit()
        }
    }

    Text {
        visible: gs.isPrimary && !gs.preview && gs.st.config.showHostname && gs.st.hostname !== ""
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.leftMargin: 20 * gs.u
        anchors.topMargin: 14 * gs.u
        text: gs.st.hostname
        color: Qt.rgba(1, 1, 1, 0.86)
        font.family: gs.fam
        font.pixelSize: 12.5 * gs.u * gs.ts
        font.weight: Font.Medium
        opacity: gs.shown && !gs.leaving ? 0.92 : 0
        z: 10
        Behavior on opacity { NumberAnimation { duration: gs.animBase; easing.type: Easing.OutQuint } }
        layer.enabled: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 0.5; shadowOpacity: 0.35; shadowVerticalOffset: 1 }
    }

    Row {
        id: topStatus
        visible: gs.isPrimary
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 11 * gs.u
        anchors.rightMargin: 18 * gs.u
        spacing: 8 * gs.u
        opacity: gs.shown && !gs.leaving ? 0.96 : 0
        z: 10
        Behavior on opacity { NumberAnimation { duration: gs.animBase; easing.type: Easing.OutQuint } }

        Item {
            id: kbBtn
            visible: gs.shortKb !== ""
            width: kbRow.implicitWidth + 14 * gs.u
            height: 26 * gs.u * gs.ts
            anchors.verticalCenter: parent.verticalCenter

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: gs.openMenu === "kb"
                    ? Qt.rgba(1, 1, 1, 0.24)
                    : (kbMa.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : "transparent")
            }

            Row {
                id: kbRow
                anchors.centerIn: parent
                spacing: 5 * gs.u

                Text {
                    text: gs.shortKb
                    color: "white"
                    font.family: gs.fam
                    font.pixelSize: 12.5 * gs.u * gs.ts
                    font.weight: Font.Medium
                    anchors.verticalCenter: parent.verticalCenter
                }
                Glyph {
                    kind: "keyboard"
                    width: 15 * gs.u * gs.ts
                    height: width
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            MouseArea {
                id: kbMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: gs.toggleMenu("kb")
            }
        }

        Item {
            id: themeBtn
            width: 26 * gs.u * gs.ts
            height: width
            anchors.verticalCenter: parent.verticalCenter

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: themeMa.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : "transparent"
            }

            Glyph {
                anchors.centerIn: parent
                kind: gs.dark ? "sun" : "moon"
                width: 15.5 * gs.u * gs.ts
                height: width
                opacity: themeMa.containsMouse ? 1.0 : 0.90
            }

            MouseArea {
                id: themeMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    gs.st.toggleDarkMode();
                    gs.st.poke();
                }
            }
        }

        Item {
            id: a11yBtn
            width: 26 * gs.u * gs.ts
            height: width
            anchors.verticalCenter: parent.verticalCenter

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: gs.openMenu === "a11y"
                    ? Qt.rgba(1, 1, 1, 0.24)
                    : (gs.st.anyA11yActive
                        ? Qt.rgba(0.04, 0.52, 1.0, 0.65)
                        : (a11yMa.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : "transparent"))
            }

            Glyph {
                anchors.centerIn: parent
                kind: "accessibility"
                width: 16 * gs.u * gs.ts
                height: width
                opacity: a11yMa.containsMouse || gs.openMenu === "a11y" || gs.st.anyA11yActive ? 1.0 : 0.90
            }

            MouseArea {
                id: a11yMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: gs.toggleMenu("a11y")
            }
        }

        Item {
            id: batItem
            readonly property var dev: UPower.displayDevice
            readonly property bool hasBat: dev && dev.isLaptopBattery
            readonly property int pct: hasBat ? Math.round(dev.percentage <= 1.0 ? dev.percentage * 100 : dev.percentage) : 0
            readonly property bool charging: hasBat && (dev.state === UPowerDeviceState.Charging || dev.state === UPowerDeviceState.FullyCharged)
            visible: hasBat
            width: 26 * gs.u
            height: 12 * gs.u
            anchors.verticalCenter: parent.verticalCenter

            Rectangle {
                id: batBody
                width: parent.width - 3 * gs.u
                height: parent.height
                radius: 3.5 * gs.u
                color: "transparent"
                border.width: Math.max(1, 1.2 * gs.u)
                border.color: Qt.rgba(1, 1, 1, 0.72)

                Rectangle {
                    x: 2 * gs.u
                    y: 2 * gs.u
                    height: parent.height - 4 * gs.u
                    width: Math.max(2 * gs.u, (parent.width - 4 * gs.u) * batItem.pct / 100)
                    radius: 1.8 * gs.u
                    color: batItem.charging ? "#34c759" : (batItem.pct <= 20 ? "#ff453a" : "white")
                }
            }
            Rectangle {
                x: batBody.width + 1 * gs.u
                anchors.verticalCenter: batBody.verticalCenter
                width: 1.5 * gs.u
                height: 4 * gs.u
                radius: Math.max(1, gs.u)
                color: Qt.rgba(1, 1, 1, 0.72)
            }
        }

        Glyph {
            visible: gs.st.ethernet && gs.st.wifiLevel <= 0
            kind: "ethernet"
            width: 16 * gs.u
            height: width
            anchors.verticalCenter: parent.verticalCenter
        }

        Glyph {
            visible: gs.st.wifiLevel > 0 || (gs.st.wifiLevel === 0 && !gs.st.ethernet)
            kind: "wifi"
            level: Math.max(0, gs.st.wifiLevel)
            flag: gs.st.wifiLevel === 0
            width: 16 * gs.u
            height: width
            anchors.verticalCenter: parent.verticalCenter
        }

        Item {
            id: pwrBtn
            width: 26 * gs.u * gs.ts
            height: width
            anchors.verticalCenter: parent.verticalCenter

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: gs.openMenu === "power"
                    ? Qt.rgba(1, 1, 1, 0.24)
                    : (pwrBtnMa.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : "transparent")
            }

            Glyph {
                anchors.centerIn: parent
                kind: "shutdown"
                width: 15.5 * gs.u * gs.ts
                height: width
                opacity: pwrBtnMa.containsMouse || gs.openMenu === "power" ? 1.0 : 0.90
            }

            MouseArea {
                id: pwrBtnMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: gs.toggleMenu("power")
            }
        }
    }

    GreeterMenu {
        visible: gs.isPrimary && (gs.openMenu === "power" || gs.openMenu === "kb" || gs.openMenu === "a11y")
        mode: gs.openMenu === "kb" ? "keyboard" : (gs.openMenu === "a11y" ? "a11y" : "power")
        preview: gs.preview
        anchors.top: topStatus.bottom
        anchors.topMargin: 8 * gs.u
        anchors.right: parent.right
        anchors.rightMargin: 16 * gs.u
        z: 30
        st: gs.st
        glassSrc: glassTex
        glassFrame: gs
        u: gs.u
        fontFamily: gs.fam
        onClosed: gs.openMenu = ""
        onPickOtherUser: {
            gs.openMenu = "";
            if (gs.st.customUserMode && gs.st.users.length > 0) {
                gs.st.selectUserByIndex(0);
                gs.activeField = "password";
            } else {
                gs.st.enterCustomUserMode();
                gs.activeField = "username";
            }
            gs.forceActiveFocus();
        }
    }

    Item {
        id: clockBlock
        anchors.horizontalCenter: parent.horizontalCenter
        y: gs.shown && !gs.leaving ? gs.clockTopY : Math.round(gs.clockTopY * 0.56)
        width: Math.max(dateTxt.implicitWidth, timeItem.width, bannerTxt.visible ? bannerTxt.implicitWidth : 0)
        height: dateTxt.implicitHeight + timeItem.height + (bannerTxt.visible ? bannerTxt.implicitHeight + 8 * gs.u : 0)
        Behavior on y { NumberAnimation { duration: gs.animBase; easing.type: Easing.OutQuint } }

        MorphText {
            id: dateTxt
            horizontalAlignment: Text.AlignHCenter
            renderType: Text.NativeRendering
            anchors.horizontalCenter: parent.horizontalCenter
            text: I18n.locale().toString(gs.st.now, gs.ckShortDate ? I18n.tr("ddd MMM d") : I18n.tr("dddd, MMMM d"))
            color: Qt.rgba(1, 1, 1, 0.92)
            font.family: gs.fam
            font.pixelSize: 23 * gs.u * (gs.st.largeText ? 1.12 : 1.0)
            font.weight: Font.DemiBold
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 0.6; shadowOpacity: 0.28; shadowVerticalOffset: 1 }
        }

        Item {
            id: timeItem
            anchors.top: dateTxt.bottom
            anchors.topMargin: -12 * gs.u
            anchors.horizontalCenter: parent.horizontalCenter
            width: timeTxt.implicitWidth + 40 * gs.u
            height: timeTxt.implicitHeight
            readonly property real mp: Math.max(48 * gs.u, gs.clockPx * 0.45)

            MorphText {
                id: timeTxt
                anchors.centerIn: parent
                horizontalAlignment: Text.AlignHCenter
                duration: gs.animOn ? 520 : 1
                useBlur: false
                animateWidth: false
                stretch: false
                scaleIn: 1.03
                scaleOut: 0.97
                text: gs.clockOverride !== ""
                    ? gs.clockOverride
                    : (gs.st.use24h
                        ? Qt.formatTime(gs.st.now, "H:mm")
                        : ((gs.st.now.getHours() % 12) || 12) + Qt.formatTime(gs.st.now, ":mm"))
                color: "white"
                font.family: gs.fam
                font.pixelSize: gs.clockPx
                font.weight: Font.Bold
                font.letterSpacing: -1.5 * gs.u
                renderType: Text.QtRendering
                visible: false
            }

            ShaderEffectSource {
                id: timeMaskRaw
                sourceItem: timeTxt
                hideSource: true
                visible: false
                smooth: true
                sourceRect: Qt.rect(-timeItem.mp, -timeItem.mp, timeTxt.width + 2 * timeItem.mp, timeTxt.height + 2 * timeItem.mp)
            }

            MultiEffect {
                id: timeMaskFx
                width: timeMaskRaw.sourceRect.width
                height: timeMaskRaw.sourceRect.height
                source: timeMaskRaw
                blurEnabled: true
                blurMax: 48
                blur: timeTxt.morphBlur
                autoPaddingEnabled: false
                visible: false
            }

            ShaderEffectSource {
                id: timeMask
                sourceItem: timeMaskFx
                visible: false
                smooth: true
            }

            MultiEffect {
                id: timeHeightFx
                width: timeMaskFx.width
                height: timeMaskFx.height
                source: timeMask
                blurEnabled: true
                blurMax: 16
                blur: Math.max(0.14, Math.min(0.55, gs.clockPx * 0.035 / 16))
                autoPaddingEnabled: false
                visible: false
            }

            ShaderEffectSource {
                id: timeHeight
                sourceItem: timeHeightFx
                visible: false
                smooth: true
            }

            MultiEffect {
                x: timeTxt.x - timeItem.mp
                y: timeTxt.y - timeItem.mp + 6 * gs.u
                width: timeMaskFx.width
                height: timeMaskFx.height
                source: timeMask
                blurEnabled: true
                blurMax: 64
                blur: 1.0
                colorization: 1.0
                colorizationColor: "black"
                brightness: -1.0
                opacity: gs.ckGlass ? 0.20 : 0.12
            }

            ShaderEffect {
                id: timeGlass
                x: timeTxt.x - timeItem.mp
                y: timeTxt.y - timeItem.mp
                width: timeMaskFx.width
                height: timeMaskFx.height
                fragmentShader: Qt.resolvedUrl("glasstext.frag.qsb")
                readonly property point fp: {
                    gs.clockPx; clockBlock.y; clockBlock.x; timeItem.x; timeTxt.x; timeTxt.width;
                    return timeGlass.mapToItem(gs, 0, 0);
                }
                property variant src: glassTex
                property variant mask: timeMask
                property variant hmap: timeHeight
                property vector2d itemSize: Qt.vector2d(width, height)
                property vector2d srcSize: Qt.vector2d(gs.width, gs.height)
                property vector2d srcOffset: Qt.vector2d(fp.x, fp.y)
                property real mode: gs.ckGlass ? 1 : 0
                property real intensity: gs.ckGlass ? gs.ckIntensity : 0.55 + 0.4 * gs.ckIntensity
                property real refract: (6 + 4 * (1 - gs.ckIntensity)) * gs.u
                property real bevel: 4.5
                property color tint: "#ffffff"
                property vector2d lightDir: Qt.vector2d(-0.6, -0.8)
            }

            Text {
                visible: timeGlass.status === ShaderEffect.Error
                anchors.fill: timeTxt
                text: timeTxt.text
                font: timeTxt.font
                horizontalAlignment: Text.AlignHCenter
                color: Qt.rgba(1, 1, 1, 0.9)
            }
        }

        Text {
            id: bannerTxt
            visible: gs.st.config.bannerMessage !== ""
            anchors.top: timeItem.bottom
            anchors.topMargin: 6 * gs.u
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(implicitWidth, 480 * gs.u)
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
            text: gs.st.config.bannerMessage
            color: Qt.rgba(1, 1, 1, 0.86)
            font.family: gs.fam
            font.pixelSize: 12.5 * gs.u * gs.ts
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 0.45; shadowOpacity: 0.35; shadowVerticalOffset: 1 }
        }
    }

    Column {
        id: loginCluster
        visible: gs.isPrimary
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: gs.loginBottomMargin
        Behavior on anchors.bottomMargin { NumberAnimation { duration: gs.animFast; easing.type: Easing.OutCubic } }
        spacing: 9 * gs.u
        width: Math.max(272 * gs.u * (gs.st.largeText ? 1.12 : 1.0), userRow.implicitWidth)

        property real shakeOffset: 0
        transform: Translate { x: loginCluster.shakeOffset }
        SequentialAnimation {
            id: shakeAnim
            NumberAnimation { target: loginCluster; property: "shakeOffset"; to: -14 * gs.u; duration: 55; easing.type: Easing.OutQuint }
            NumberAnimation { target: loginCluster; property: "shakeOffset"; to: 12 * gs.u; duration: 75; easing.type: Easing.InOutQuad }
            NumberAnimation { target: loginCluster; property: "shakeOffset"; to: -8 * gs.u; duration: 70; easing.type: Easing.InOutQuad }
            NumberAnimation { target: loginCluster; property: "shakeOffset"; to: 5 * gs.u; duration: 65; easing.type: Easing.InOutQuad }
            NumberAnimation { target: loginCluster; property: "shakeOffset"; to: 0; duration: 80; easing.type: Easing.OutQuint }
        }

        Row {
            id: userRow
            visible: !gs.st.customUserMode && gs.st.users.length > 0
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 14 * gs.u

            Repeater {
                model: gs.st.users
                delegate: Item {
                    id: uTile
                    required property var modelData
                    required property int index
                    readonly property bool selected: gs.st.userIndex === index
                    width: (gs.st.users.length === 1 || selected ? 56 : 46) * gs.u
                    height: width
                    opacity: selected ? 1.0 : 0.62
                    anchors.verticalCenter: parent.verticalCenter
                    Behavior on width { NumberAnimation { duration: gs.animFast; easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: gs.animFast } }

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: Qt.rgba(1, 1, 1, 0.16)
                        border.width: gs.hc && uTile.selected ? 2 : 1
                        border.color: Qt.rgba(1, 1, 1, uTile.selected ? (gs.hc ? 0.95 : 0.34) : 0.18)
                        clip: true

                        Image {
                            id: avImg
                            anchors.fill: parent
                            source: uTile.modelData.avatar !== "" ? "file://" + uTile.modelData.avatar : ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            smooth: true
                            mipmap: true
                            sourceSize: Qt.size(256, 256)
                            visible: status === Image.Ready
                            layer.enabled: true
                            layer.smooth: true
                            layer.effect: MultiEffect {
                                maskEnabled: true
                                maskSource: avMask
                                maskThresholdMin: 0.5
                                maskSpreadAtMin: 1.0
                            }
                        }

                        Item {
                            id: avMask
                            anchors.fill: avImg
                            layer.enabled: true
                            layer.smooth: true
                            visible: false
                            Rectangle { anchors.fill: parent; radius: width / 2; color: "black" }
                        }

                        Text {
                            visible: avImg.status !== Image.Ready
                            anchors.centerIn: parent
                            text: uTile.modelData.initials
                            color: "white"
                            font.family: gs.fam
                            font.pixelSize: (uTile.selected ? 19 : 16) * gs.u
                            font.weight: Font.DemiBold
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: gs.st.users.length > 1 ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            gs.st.poke();
                            gs.st.selectUserByIndex(uTile.index);
                            gs.activeField = "password";
                            gs.forceActiveFocus();
                        }
                    }
                }
            }
        }

        Text {
            visible: !gs.st.customUserMode && gs.st.activeDisplayName !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            text: gs.st.activeDisplayName
            color: "white"
            font.family: gs.fam
            font.pixelSize: 14.5 * gs.u * gs.ts
            font.weight: Font.DemiBold
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 0.5; shadowOpacity: 0.35; shadowVerticalOffset: 1 }
        }

        Item {
            id: userBox
            visible: gs.st.customUserMode
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.round(228 * gs.u * (gs.st.largeText ? 1.12 : 1.0))
            height: Math.round(36 * gs.u * gs.ts)

            Glass {
                visible: !gs.hc
                anchors.fill: parent
                src: glassTex
                frame: gs
                cornerR: height / 2
                thickness: 18
                uiScale: gs.u
                tint: gs.dark ? 0.50 : 0.72
                rim: 0.45
                shadowAmt: 0.38
                dark: gs.dark
            }
            Rectangle {
                visible: gs.hc
                anchors.fill: parent
                radius: height / 2
                color: gs.dark ? "#0d0f14" : "#ffffff"
                border.width: 2
                border.color: gs.dark ? "#ffffff" : "#111318"
            }
            Text {
                anchors.left: parent.left
                anchors.leftMargin: 15 * gs.u
                anchors.right: parent.right
                anchors.rightMargin: 15 * gs.u
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
                text: gs.st.customUsername !== "" ? gs.st.customUsername : I18n.tr("Username")
                color: gs.st.customUsername !== "" ? gs.pillInk : gs.pillMuted
                font.family: gs.fam
                font.pixelSize: 13 * gs.u * gs.ts
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.IBeamCursor
                onClicked: {
                    gs.activeField = "username";
                    gs.forceActiveFocus();
                    gs.st.poke();
                }
            }
        }

        Item {
            id: pwBox
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.round((gs.st.input.length > 0 || gs.st.engaged ? 256 : 228) * gs.u * (gs.st.largeText ? 1.12 : 1.0))
            height: Math.round(36 * gs.u * gs.ts)
            Behavior on width { NumberAnimation { duration: gs.animOn ? 420 : 1; easing.type: Easing.OutQuint } }

            readonly property bool pressed: pwMa.pressed || gs.enterHeld
            readonly property bool showEye: !gs.st.echoInput && (gs.st.input.length > 0 || gs.showPassword || pwMa.containsMouse || eyeMa.containsMouse)

            transform: Scale {
                origin.x: pwBox.width / 2
                origin.y: pwBox.height / 2
                xScale: pwBox.pressed ? 1.03 : 1.0
                yScale: pwBox.pressed ? 0.90 : 1.0
                Behavior on xScale { NumberAnimation { duration: gs.animOn ? (pwBox.pressed ? 130 : 380) : 1; easing.type: Easing.OutQuint } }
                Behavior on yScale { NumberAnimation { duration: gs.animOn ? (pwBox.pressed ? 130 : 380) : 1; easing.type: Easing.OutQuint } }
            }

            Glass {
                visible: !gs.hc
                anchors.fill: parent
                src: glassTex
                frame: gs
                cornerR: height / 2
                thickness: 18
                uiScale: gs.u
                tint: gs.dark ? 0.50 : 0.72
                rim: 0.45
                shadowAmt: 0.38
                dark: gs.dark
            }

            Rectangle {
                visible: gs.hc
                anchors.fill: parent
                radius: height / 2
                color: gs.dark ? "#0d0f14" : "#ffffff"
                border.width: 2
                border.color: gs.dark ? "#ffffff" : "#111318"
            }

            MouseArea {
                id: pwMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.IBeamCursor
                onPressed: {
                    gs.activeField = "password";
                    gs.forceActiveFocus();
                    gs.st.poke();
                }
            }

            ContourGlow {
                visible: !gs.hc
                cornerR: pwBox.height / 2
                pad: 14 * gs.u
                hovered: pwMa.containsMouse || pwBox.pressed
                boost: pwBox.pressed ? 1.5 : 1.0
                at: pwMa.containsMouse ? Qt.point(pwMa.mouseX, pwMa.mouseY) : Qt.point(pwBox.width / 2, 0)
                glowColor: "white"
            }

            Rectangle {
                id: caret
                visible: gs.st.input.length === 0 && gs.activeField === "password" && !gs.st.busy
                x: 14 * gs.u
                anchors.verticalCenter: parent.verticalCenter
                width: 1.5 * gs.u
                height: 15 * gs.u * gs.ts
                radius: 1
                color: gs.pillInk

                SequentialAnimation on opacity {
                    loops: Animation.Infinite
                    running: caret.visible && gs.animOn
                    NumberAnimation { to: 0.88; duration: 500 }
                    NumberAnimation { to: 0.18; duration: 500 }
                }
            }

            Row {
                id: pwControls
                anchors.right: parent.right
                anchors.rightMargin: 5 * gs.u
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4 * gs.u
                z: 4

                Item {
                    id: capsIcon
                    visible: gs.st.capsLock
                    width: 22 * gs.u * gs.ts
                    height: width
                    anchors.verticalCenter: parent.verticalCenter

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: gs.dark ? Qt.rgba(1.0, 0.84, 0.04, 0.22) : Qt.rgba(0.70, 0.31, 0.0, 0.15)
                    }

                    Glyph {
                        anchors.centerIn: parent
                        kind: "capslock"
                        color: gs.capsTint
                        width: 13.5 * gs.u * gs.ts
                        height: width
                    }
                }

                Item {
                    id: eyeBtn
                    visible: pwBox.showEye
                    width: 24 * gs.u * gs.ts
                    height: width
                    anchors.verticalCenter: parent.verticalCenter

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: eyeMa.containsMouse
                            ? (gs.dark ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(0, 0, 0, 0.10))
                            : "transparent"
                    }

                    Glyph {
                        anchors.centerIn: parent
                        kind: gs.showPassword ? "eye-off" : "eye"
                        color: gs.pillInk
                        opacity: eyeMa.containsMouse || gs.showPassword ? 0.96 : 0.72
                        width: 15 * gs.u * gs.ts
                        height: width
                    }

                    MouseArea {
                        id: eyeMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            gs.showPassword = !gs.showPassword;
                            gs.st.poke();
                            gs.forceActiveFocus();
                        }
                    }
                }

                Item {
                    id: goBtn
                    readonly property bool on: gs.st.input.length > 0 || gs.st.busy
                    visible: on
                    width: 25 * gs.u * gs.ts
                    height: width
                    anchors.verticalCenter: parent.verticalCenter

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: gs.dark
                            ? Qt.rgba(1, 1, 1, goMa.pressed ? 0.42 : 0.26)
                            : Qt.rgba(0, 0, 0, goMa.pressed ? 0.24 : 0.14)
                        visible: !gs.st.busy
                    }

                    Glyph {
                        anchors.centerIn: parent
                        visible: !gs.st.busy
                        kind: "arrow"
                        color: gs.pillInk
                        width: 16 * gs.u * gs.ts
                        height: width
                    }

                    Canvas {
                        anchors.fill: parent
                        visible: gs.st.busy
                        onWidthChanged: requestPaint()
                        onPaint: {
                            var c = getContext("2d");
                            c.reset();
                            var w = width;
                            c.strokeStyle = gs.pillInk;
                            c.lineWidth = Math.max(1.6, w * 0.09);
                            c.lineCap = "round";
                            c.beginPath();
                            c.arc(w / 2, w / 2, w * 0.36, 0, Math.PI * 1.4);
                            c.stroke();
                        }
                        RotationAnimator on rotation {
                            from: 0
                            to: 360
                            duration: 800
                            loops: Animation.Infinite
                            running: gs.st.busy
                        }
                    }

                    MouseArea {
                        id: goMa
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: gs.submitAuth()
                    }
                }
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 16 * gs.u
                anchors.right: pwControls.left
                anchors.rightMargin: 6 * gs.u
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
                text: gs.st.promptMessage !== "" ? gs.st.promptMessage : I18n.tr("Enter Password")
                color: gs.pillMuted
                font.family: gs.fam
                font.pixelSize: 13 * gs.u * gs.ts
                opacity: gs.st.input.length === 0 ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 140 } }
            }

            Text {
                visible: gs.revealPassword && gs.st.input.length > 0
                anchors.left: parent.left
                anchors.leftMargin: 15 * gs.u
                anchors.right: pwControls.left
                anchors.rightMargin: 6 * gs.u
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideLeft
                text: gs.st.input
                color: gs.pillInk
                font.family: gs.fam
                font.pixelSize: 13 * gs.u * gs.ts
            }

            ListModel { id: dotModel }

            function syncDots() {
                var want = gs.revealPassword ? 0 : gs.st.input.length;
                var alive = 0;
                for (var i = 0; i < dotModel.count; i++) {
                    if (!dotModel.get(i).dying) alive++;
                }
                while (alive < want) {
                    dotModel.append({ dying: false });
                    alive++;
                }
                for (var k = dotModel.count - 1; k >= 0 && alive > want; k--) {
                    if (!dotModel.get(k).dying) {
                        dotModel.setProperty(k, "dying", true);
                        alive--;
                    }
                }
            }

            Connections {
                target: gs.st
                function onInputChanged() { pwBox.syncDots(); }
                function onEchoInputChanged() { pwBox.syncDots(); }
            }

            Connections {
                target: gs
                function onShowPasswordChanged() { pwBox.syncDots(); }
            }

            Item {
                visible: !gs.revealPassword
                anchors.left: parent.left
                anchors.leftMargin: 15 * gs.u
                anchors.right: pwControls.left
                anchors.rightMargin: 6 * gs.u
                anchors.verticalCenter: parent.verticalCenter
                height: 14 * gs.u * gs.ts
                clip: true

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    x: Math.min(0, parent.width - width)
                    Behavior on x { NumberAnimation { duration: gs.animFast; easing.type: Easing.OutCubic } }

                    Repeater {
                        model: dotModel
                        delegate: Item {
                            id: dotCell
                            required property bool dying
                            property real grow: 0
                            width: 11 * gs.u * gs.ts * grow
                            height: 14 * gs.u * gs.ts
                            Component.onCompleted: grow = 1
                            onDyingChanged: if (dying) { grow = 0; dotGone.start(); }
                            Behavior on grow { NumberAnimation { duration: gs.animOn ? (dotCell.dying ? 180 : 220) : 1; easing.type: Easing.OutCubic } }

                            Rectangle {
                                x: 2 * gs.u
                                anchors.verticalCenter: parent.verticalCenter
                                width: 6.5 * gs.u * gs.ts
                                height: width
                                radius: width / 2
                                color: gs.pillInk
                                opacity: dotCell.grow
                                scale: 0.35 + 0.65 * dotCell.grow
                            }

                            Timer {
                                id: dotGone
                                interval: 230
                                running: false
                                onTriggered: {
                                    for (var j = dotModel.count - 1; j >= 0; j--) {
                                        if (dotModel.get(j).dying) {
                                            dotModel.remove(j);
                                            break;
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        MorphText {
            anchors.horizontalCenter: parent.horizontalCenter
            horizontalAlignment: Text.AlignHCenter
            text: gs.st.errorMessage !== ""
                ? I18n.tr(gs.st.errorMessage)
                : (gs.st.infoMessage !== ""
                    ? gs.st.infoMessage
                    : (gs.st.capsLock
                        ? I18n.tr("Caps Lock is on")
                        : I18n.tr("Your password is required to log in")))
            color: gs.st.errorMessage !== ""
                ? Qt.rgba(1, 0.78, 0.76, 0.98)
                : (gs.st.capsLock ? "#ffe066" : Qt.rgba(1, 1, 1, 0.78))
            font.family: gs.fam
            font.pixelSize: 11.5 * gs.u * gs.ts
            font.weight: gs.st.capsLock || gs.st.errorMessage !== "" ? Font.Medium : Font.Normal
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 0.4; shadowOpacity: 0.35; shadowVerticalOffset: 1 }
        }
    }

    Item {
        id: sessionPill
        visible: gs.isPrimary && gs.st.sessions.length > 0 && gs.st.activeSession !== null
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 20 * gs.u
        anchors.bottomMargin: 18 * gs.u
        width: sessRow.implicitWidth + 22 * gs.u
        height: Math.round(30 * gs.u * gs.ts)
        opacity: gs.shown && !gs.leaving ? 1 : 0
        z: 12
        Behavior on opacity { NumberAnimation { duration: gs.animBase; easing.type: Easing.OutQuint } }

        Glass {
            visible: !gs.hc
            anchors.fill: parent
            src: glassTex
            frame: gs
            cornerR: height / 2
            thickness: 16
            uiScale: gs.u
            tint: gs.dark ? 0.50 : 0.72
            rim: 0.45
            shadowAmt: 0.35
            dark: gs.dark
        }

        Rectangle {
            visible: gs.hc
            anchors.fill: parent
            radius: height / 2
            color: gs.dark ? "#0d0f14" : "#ffffff"
            border.width: 2
            border.color: gs.dark ? "#ffffff" : "#111318"
        }

        Row {
            id: sessRow
            anchors.centerIn: parent
            spacing: 6 * gs.u

            Glyph {
                kind: "session"
                color: gs.pillInk
                width: 14 * gs.u * gs.ts
                height: width
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                text: gs.st.activeSession ? gs.st.activeSession.name : ""
                color: gs.pillInk
                font.family: gs.fam
                font.pixelSize: 12 * gs.u * gs.ts
                font.weight: Font.Medium
                anchors.verticalCenter: parent.verticalCenter
            }

            Glyph {
                visible: gs.st.sessions.length > 1
                kind: "chevron-down"
                color: gs.pillMuted
                width: 12 * gs.u * gs.ts
                height: width
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: gs.st.sessions.length > 1 ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: {
                if (gs.st.sessions.length > 1) gs.toggleMenu("session");
            }
        }
    }

    GreeterMenu {
        visible: gs.isPrimary && gs.openMenu === "session"
        mode: "session"
        preview: gs.preview
        anchors.right: sessionPill.right
        anchors.bottom: sessionPill.top
        anchors.bottomMargin: 8 * gs.u
        z: 30
        st: gs.st
        glassSrc: glassTex
        glassFrame: gs
        u: gs.u
        fontFamily: gs.fam
        onClosed: gs.openMenu = ""
    }

    GreeterOsk {
        id: oskPanel
        visible: gs.isPrimary && gs.st.oskOpen
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 16 * gs.u
        z: 25
        st: gs.st
        glassSrc: glassTex
        glassFrame: gs
        u: gs.u
        fontFamily: gs.fam
        onTypeChar: ch => gs.typeIntoActive(ch)
        onBackspace: gs.backspaceActive(false)
        onSubmit: {
            if (gs.st.customUserMode && gs.activeField === "username")
                gs.activeField = "password";
            else
                gs.submitAuth();
        }
        onCloseRequested: gs.st.toggleOsk()
    }

    // Kernel LED / XKB state lags slightly behind Key_CapsLock press.
    Timer {
        id: capsSoon
        interval: 120
        running: false
        onTriggered: gs.st.checkCaps()
    }

    Keys.onReleased: event => {
        if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && !event.isAutoRepeat)
            gs.enterHeld = false;
    }

    Keys.onPressed: event => {
        if (!gs.isPrimary) gs.requestPrimary();
        gs.st.poke();
        if (event.key === Qt.Key_CapsLock) {
            if (gs.preview) gs.st.togglePreviewCaps();
            else capsSoon.restart();
        }

        var ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        if (gs.preview && ctrl && event.key === Qt.Key_Q) {
            gs.requestPreviewQuit();
            event.accepted = true;
            return;
        }
        if (gs.st.busy || gs.leaving) {
            event.accepted = true;
            return;
        }

        if (ctrl && event.key === Qt.Key_H && !gs.st.echoInput) {
            gs.showPassword = !gs.showPassword;
            event.accepted = true;
            return;
        }

        if (event.key === Qt.Key_Tab) {
            if (gs.st.customUserMode)
                gs.activeField = gs.activeField === "username" ? "password" : "username";
            event.accepted = true;
            return;
        }

        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (gs.st.customUserMode && gs.activeField === "username") {
                gs.activeField = "password";
            } else {
                gs.enterHeld = true;
                if (!event.isAutoRepeat) gs.submitAuth();
            }
            event.accepted = true;
            return;
        }

        if (event.key === Qt.Key_Escape) {
            if (gs.openMenu !== "") {
                gs.openMenu = "";
                gs.st.pendingPowerAction = "";
            } else if (gs.st.oskOpen) {
                gs.st.toggleOsk();
            } else if (gs.st.input.length > 0) {
                gs.st.input = "";
            } else if (gs.st.machine.sessionActive) {
                gs.st.cancelAuth();
            } else if (gs.preview) {
                gs.requestPreviewQuit();
            }
            event.accepted = true;
            return;
        }

        if (!gs.st.customUserMode && gs.st.input.length === 0 && gs.st.users.length > 1) {
            if (event.key === Qt.Key_Left || event.key === Qt.Key_Right) {
                var step = event.key === Qt.Key_Left ? -1 : 1;
                gs.st.selectUserByIndex((gs.st.userIndex + step + gs.st.users.length) % gs.st.users.length);
                event.accepted = true;
                return;
            }
        }

        if (event.key === Qt.Key_Backspace) {
            gs.backspaceActive(ctrl);
            event.accepted = true;
            return;
        }

        if (ctrl && event.key === Qt.Key_U) {
            gs.backspaceActive(true);
            event.accepted = true;
            return;
        }

        if (event.text !== "" && event.text.charCodeAt(0) >= 32 && !ctrl) {
            gs.typeIntoActive(event.text);
            event.accepted = true;
        }
    }

    MouseArea {
        anchors.fill: parent
        z: -1
        hoverEnabled: true
        property point last: Qt.point(-1, -1)
        onPositionChanged: mouse => {
            if (last.x >= 0 && (Math.abs(mouse.x - last.x) > 2 || Math.abs(mouse.y - last.y) > 2))
                gs.st.poke();
            last = Qt.point(mouse.x, mouse.y);
        }
        onClicked: {
            if (!gs.isPrimary) gs.requestPrimary();
            gs.openMenu = "";
            gs.st.pendingPowerAction = "";
            gs.forceActiveFocus();
            gs.st.poke();
        }
    }
}
