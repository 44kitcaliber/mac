import QtQuick
import UI
import LerpCore

MenuPopoverBase {
    id: menuPop

    required property var barPal

    readonly property string normalFont: host.fontForWeight(Font.Normal, barPal.fam)
    readonly property var rows: panel.menuModel
    readonly property var screenBar: panel.screenBar
    readonly property var visibleMenuTitles: {
        var titles = host.menuTitles || [];
        return titles.filter(function (item) {
            return item.id === "system" ? screenBar.widgetEnabled("systemMenu")
                 : item.id === "app" ? (screenBar.widgetEnabled("workspaces") || screenBar.widgetEnabled("appMenus"))
                 : screenBar.widgetEnabled("appMenus");
        });
    }

    shown: panel.isMenu
    anchorX: panel.menuDropX
    height: menuCol.height + 10
    glassTint: host.panelDarkMode ? Math.max(host.glassOpacity, 0.55) : host.glassOpacity
    rowCount: rows.length
    rowValidFn: function (i) {
        var r = rows[i];
        return !!r && r.kind !== "sep" && r.disabled !== true;
    }

    function effectiveRow(row) {
        if (!row) return row;
        if (menuPop.altHeld && row.alt) {
            return {
                kind: row.kind,
                label: row.alt.label !== undefined ? row.alt.label : row.label,
                displayLabel: row.alt.displayLabel !== undefined ? row.alt.displayLabel : row.alt.label,
                shortcut: row.alt.shortcut !== undefined ? row.alt.shortcut : row.shortcut,
                glyph: row.alt.glyph !== undefined ? row.alt.glyph : row.glyph,
                checked: row.alt.checked !== undefined ? row.alt.checked : row.checked,
                confirm: row.alt.confirm !== undefined ? row.alt.confirm : row.confirm,
                disabled: row.alt.disabled !== undefined ? row.alt.disabled : row.disabled,
                run: row.alt.run !== undefined ? row.alt.run : row.run
            };
        }
        return row;
    }

    function activate(i) {
        i = i === undefined ? sel : i;
        if (!valid(i)) return;
        var row = effectiveRow(rows[i]);
        if (row.confirm === true && panel.armed !== row.label) { panel.armed = row.label; return; }
        panel.pop = "";
        if (row.run) row.run();
    }

    function resetSel() { sel = firstValid(); }

    function step(d) {
        var titles = visibleMenuTitles;
        if (titles.length < 2) return;
        var i = -1;
        for (var k = 0; k < titles.length; k++) if (titles[k].id === panel.pop) i = k;
        if (i < 0) return;
        var next = titles[(i + d + titles.length) % titles.length];
        if (next && next.id !== panel.pop) panel.openPop(next.id, menuPop.x + 4);
    }

    onRowsChanged: resetSel()
    onActivated: idx => activate(idx)
    onRightPressed: step(1)
    onLeftPressed: step(-1)

    Connections {
        target: menuPop.panel
        function onPopChanged() { if (menuPop.panel.isMenu) menuPop.resetSel(); }
        function onMenuModelChanged() { menuPop.resetSel(); }
    }

    Column {
        id: menuCol
        x: 5; y: 5
        width: parent.width - 10

        Repeater {
            model: panel.menuModel
            delegate: Item {
                id: it
                required property var modelData
                required property int index
                readonly property bool isSep: modelData.kind === "sep"
                readonly property var eff: isSep ? modelData : menuPop.effectiveRow(modelData)
                readonly property bool armedNow: !isSep && eff.confirm === true && panel.armed === eff.label
                readonly property bool off: !isSep && eff.disabled === true
                readonly property bool keySel: !isSep && menuPop.sel === it.index
                readonly property bool hot: !isSep && !off && (ima.containsMouse || keySel)
                readonly property color labelCol: host.panelDarkMode ? Qt.rgba(1, 1, 1, 0.90) : Qt.rgba(0, 0, 0, 0.85)
                readonly property color iconCol: host.panelDarkMode ? Qt.rgba(1, 1, 1, 0.96) : Qt.rgba(0, 0, 0, 0.88)
                readonly property color tertiaryCol: host.panelDarkMode ? Qt.rgba(1, 1, 1, 0.34) : Qt.rgba(0, 0, 0, 0.34)
                readonly property color hoverFill: Qt.rgba(host.accent.r, host.accent.g, host.accent.b, host.panelDarkMode ? 0.85 : 0.88)
                width: menuCol.width
                height: isSep ? 11 : 24
                Accessible.role: Accessible.MenuItem
                Accessible.name: it.isSep ? "" : I18n.tr(it.eff.label)
                Accessible.description: it.armedNow ? I18n.tr("Click again to confirm") : ""
                Accessible.checkable: !it.isSep && it.eff.checked !== undefined
                Accessible.checked: !it.isSep && it.eff.checked === true
                Accessible.focusable: !it.isSep && !it.off
                Accessible.focused: it.keySel
                Accessible.onPressAction: if (!it.isSep && !it.off) menuPop.activate(it.index)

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
                    color: it.armedNow ? "#FF453A" : it.hoverFill
                    border.width: it.keySel && menuPop.kbNav ? 1.5 : 0
                    border.color: Qt.rgba(1, 1, 1, 0.75)
                }
                BarGlyph {
                    visible: !it.isSep && it.eff.glyph !== undefined
                    x: 9
                    anchors.verticalCenter: parent.verticalCenter
                    width: 15; height: 15
                    kind: it.eff.glyph === "moon" ? "m_sleep"
                        : it.eff.glyph === "gear" ? "m_settings"
                        : (it.eff.glyph !== undefined ? it.eff.glyph : "")
                    color: it.hot ? "#FFFFFF" : (it.off ? it.tertiaryCol : it.iconCol)
                }
                Text {
                    visible: !it.isSep && it.eff.checked === true
                    x: 4
                    anchors.verticalCenter: parent.verticalCenter
                    text: "\u2713"
                    color: it.hot ? "#FFFFFF" : it.labelCol
                    font.family: menuPop.normalFont
                    font.pixelSize: 13
                    renderType: Text.NativeRendering
                }
                Text {
                    visible: !it.isSep
                    x: panel.menuLead ? 32 : 16
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - x - 12 - (sc.visible ? sc.implicitWidth + 10 : 0)
                    elide: Text.ElideRight
                    text: it.isSep ? "" : (it.armedNow ? I18n.tr("Click again to confirm") : (it.eff.displayLabel !== undefined ? it.eff.displayLabel : I18n.tr(it.eff.label)))
                    color: it.hot ? "#FFFFFF" : (it.off ? it.tertiaryCol : it.labelCol)
                    font.family: menuPop.normalFont
                    font.pixelSize: 13
                    font.weight: Font.Normal
                    renderType: Text.NativeRendering
                }
                Text {
                    id: sc
                    visible: !it.isSep && !!it.eff.shortcut
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: it.isSep ? "" : (it.eff.shortcut || "")
                    color: it.hot ? Qt.rgba(1, 1, 1, 0.85) : it.tertiaryCol
                    font.family: menuPop.normalFont
                    font.pixelSize: 13
                    renderType: Text.NativeRendering
                }
                MouseArea {
                    id: ima
                    anchors.fill: parent
                    enabled: !it.isSep && !it.off
                    hoverEnabled: true
                    onEntered: { menuPop.sel = it.index; menuPop.kbNav = false; }
                    onClicked: menuPop.activate(it.index)
                }
            }
        }
    }
}
