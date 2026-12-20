import QtQuick
import UI
import Lerp.Core

MenuPopoverBase {
    id: imePop

    required property var barPal

    readonly property string normalFont: host.fontForWeight(Font.Normal, barPal.fam)
    readonly property string demiFont: host.fontForWeight(Font.DemiBold, barPal.fam)
    readonly property var rows: {
        var list = [];
        var ims = host.imeItems || [];
        for (var i = 0; i < ims.length; i++) {
            var im = ims[i];
            list.push({
                kind: "im",
                id: im.id,
                badge: im.badge,
                label: im.label,
                active: im.id === host.imeName
            });
        }
        if (list.length > 0)
            list.push({ kind: "sep" });
        list.push({
            kind: "action",
            label: I18n.tr("Show Emoji & Symbols"),
            glyph: "m_emoji",
            shortcut: "Super+.",
            run: function () { host.openEmojiPicker(); }
        });
        list.push({
            kind: "action",
            label: I18n.tr("Show Keyboard Viewer"),
            glyph: "m_kbviewer",
            run: function () { host.openKeyboardViewer(); }
        });
        list.push({ kind: "sep" });
        list.push({
            kind: "toggle",
            label: I18n.tr("Show Input Source Name"),
            checked: host.imeShowName,
            run: function () { host.toggleImeShowName(); }
        });
        list.push({ kind: "sep" });
        list.push({
            kind: "action",
            label: I18n.tr("Open Keyboard Settings\u2026"),
            run: function () { host.openSettings("keyboard"); }
        });
        return list;
    }

    property real latchedX: 0

    shown: panel.pop === "ime"
    width: 244
    anchorX: latchedX
    height: imeCol.height + 10
    glassTint: host.panelDarkMode ? Math.max(host.glassOpacity, 0.55) : host.glassOpacity
    rowCount: rows.length
    rowValidFn: function (i) {
        var r = rows[i];
        return !!r && r.kind !== "sep";
    }

    function activate(i) {
        i = i === undefined ? sel : i;
        if (!valid(i)) return;
        var row = rows[i];
        panel.pop = "";
        if (row.kind === "im") host.setIme(row.id);
        else if (row.run) row.run();
    }

    onShownChanged: {
        if (shown) {
            latchedX = panel.menuX - 24;
            host.refreshIme();
            sel = -1;
        }
    }
    onActivated: idx => activate(idx)

    Column {
        id: imeCol
        x: 5; y: 5
        width: parent.width - 10

        Repeater {
            model: imePop.rows
            delegate: Item {
                id: it
                required property var modelData
                required property int index
                readonly property bool isSep: modelData.kind === "sep"
                readonly property bool isIm: modelData.kind === "im"
                readonly property bool keySel: !isSep && imePop.sel === it.index
                readonly property bool hot: !isSep && (ima.containsMouse || keySel)
                readonly property color labelCol: host.panelDarkMode ? Qt.rgba(1, 1, 1, 0.90) : Qt.rgba(0, 0, 0, 0.85)
                readonly property color iconCol: host.panelDarkMode ? Qt.rgba(1, 1, 1, 0.96) : Qt.rgba(0, 0, 0, 0.88)
                readonly property color tertiaryCol: host.panelDarkMode ? Qt.rgba(1, 1, 1, 0.34) : Qt.rgba(0, 0, 0, 0.34)
                readonly property color hoverFill: Qt.rgba(host.accent.r, host.accent.g, host.accent.b, host.panelDarkMode ? 0.85 : 0.88)

                width: imeCol.width
                height: isSep ? 11 : 26

                Accessible.role: Accessible.MenuItem
                Accessible.name: it.isSep ? "" : String(it.modelData.label || "")
                Accessible.checkable: it.isIm || it.modelData.kind === "toggle"
                Accessible.checked: (it.isIm && it.modelData.active === true) || (it.modelData.checked === true)
                Accessible.focusable: !it.isSep
                Accessible.focused: it.keySel
                Accessible.onPressAction: if (!it.isSep) imePop.activate(it.index)

                Rectangle {
                    visible: it.isSep
                    y: 5
                    x: 11; width: parent.width - 22; height: 1
                    color: host.panelDarkMode ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.10)
                }

                Rectangle {
                    visible: it.hot
                    anchors.fill: parent
                    radius: 7
                    color: it.hoverFill
                    border.width: it.keySel && imePop.kbNav ? 1.5 : 0
                    border.color: Qt.rgba(1, 1, 1, 0.75)
                }

                // Checkmark for active input method or checked toggle
                Text {
                    visible: !it.isSep && ((it.isIm && it.modelData.active === true) || it.modelData.checked === true)
                    x: 8
                    width: 14
                    horizontalAlignment: Text.AlignHCenter
                    anchors.verticalCenter: parent.verticalCenter
                    text: "\u2713"
                    color: it.hot ? "#FFFFFF" : it.iconCol
                    font.family: imePop.demiFont
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    renderType: Text.NativeRendering
                }

                // Tahoe input source badge ([A], [ES], [あ])
                Rectangle {
                    visible: it.isIm
                    x: 26
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(22, imBadgeTxt.implicitWidth + 8)
                    height: 16
                    radius: 4
                    color: it.hot
                        ? Qt.rgba(1, 1, 1, 0.92)
                        : (host.panelDarkMode ? Qt.rgba(0.88, 0.89, 0.91, 0.92) : Qt.rgba(0.16, 0.17, 0.19, 0.85))
                    Text {
                        id: imBadgeTxt
                        anchors.centerIn: parent
                        text: it.isIm ? String(it.modelData.badge || "") : ""
                        color: it.hot
                            ? host.accent
                            : (host.panelDarkMode ? "#16181c" : "#ffffff")
                        font.family: imePop.demiFont
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        renderType: Text.NativeRendering
                    }
                }

                // SF Symbol for Emoji & Keyboard Viewer actions
                BarGlyph {
                    visible: !it.isSep && !!it.modelData.glyph
                    x: 29
                    anchors.verticalCenter: parent.verticalCenter
                    width: 15; height: 15
                    kind: it.modelData.glyph || ""
                    color: it.hot ? "#FFFFFF" : it.iconCol
                }

                Text {
                    visible: !it.isSep
                    x: it.isIm ? 56 : (it.modelData.glyph ? 56 : 26)
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - x - 12 - (sc.visible ? sc.implicitWidth + 10 : 0)
                    elide: Text.ElideRight
                    text: it.isSep ? "" : String(it.modelData.label || "")
                    color: it.hot ? "#FFFFFF" : it.labelCol
                    font.family: imePop.normalFont
                    font.pixelSize: 13
                    font.weight: Font.Normal
                    renderType: Text.NativeRendering
                }

                Text {
                    id: sc
                    visible: !it.isSep && !!it.modelData.shortcut
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: it.isSep ? "" : String(it.modelData.shortcut || "")
                    color: it.hot ? Qt.rgba(1, 1, 1, 0.85) : it.tertiaryCol
                    font.family: imePop.normalFont
                    font.pixelSize: 12
                    renderType: Text.NativeRendering
                }

                MouseArea {
                    id: ima
                    anchors.fill: parent
                    enabled: !it.isSep
                    hoverEnabled: true
                    onEntered: { imePop.sel = it.index; imePop.kbNav = false; }
                    onClicked: imePop.activate(it.index)
                }
            }
        }
    }
}
