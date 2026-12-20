import QtQuick
import UI
import Lerp.Core

MenuPopoverBase {
    id: menuPop

    required property var barPal

    readonly property string normalFont: host.fontForWeight(Font.Normal, barPal.fam)
    readonly property var rows: panel.menuModel

    shown: panel.isShellMenu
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

    onRowsChanged: resetSel()
    onActivated: idx => activate(idx)
    // Shell menus have no mnemonics: Alt+letter goes to the bar titles, a letter selects the next
    // row starting with the typed letters (macOS type-to-select), else tries the bar titles.
    acceptsLetters: true
    onLetterPressed: (ch, alt) => {
        kbNav = true;
        if (alt && panel.mnemonicMenu(ch, true)) return;
        var t = typeSelect(ch, function (k) { var r = effectiveRow(rows[k]); return r.displayLabel !== undefined ? r.displayLabel : I18n.tr(r.label); });
        if (t >= 0) sel = t;
        else panel.mnemonicMenu(ch, alt);
    }
    onRightPressed: panel.stepMenu(1)
    onLeftPressed: panel.stepMenu(-1)

    Connections {
        target: menuPop.panel
        function onPopChanged() { if (menuPop.panel.isShellMenu) menuPop.resetSel(); }
        function onMenuModelChanged() { menuPop.resetSel(); }
    }

    Column {
        id: menuCol
        x: 5; y: 5
        width: parent.width - 10

        Repeater {
            model: panel.menuModel
            delegate: MenuRow {
                id: it
                required property var modelData
                required property int index
                readonly property bool isSep: modelData.kind === "sep"
                readonly property var eff: isSep ? modelData : menuPop.effectiveRow(modelData)
                readonly property bool armedNow: !isSep && eff.confirm === true && panel.armed === eff.label
                readonly property bool keySel: !isSep && menuPop.sel === it.index
                host: menuPop.host
                barPal: menuPop.barPal
                fontFamily: menuPop.normalFont
                width: menuCol.width
                separator: isSep
                off: !isSep && eff.disabled === true
                selected: keySel
                focusRing: keySel && menuPop.kbNav
                danger: armedNow
                lead: panel.menuLead
                glyph: !isSep && eff.glyph !== undefined ? eff.glyph : ""
                mark: !isSep && eff.checked === true ? "check" : ""
                label: isSep ? "" : (armedNow ? I18n.tr("Click again to confirm") : (eff.displayLabel !== undefined ? eff.displayLabel : I18n.tr(eff.label)))
                shortcut: isSep ? "" : (eff.shortcut || "")
                Accessible.role: Accessible.MenuItem
                Accessible.name: it.isSep ? "" : I18n.tr(it.eff.label)
                Accessible.description: it.armedNow ? I18n.tr("Click again to confirm") : ""
                Accessible.checkable: !it.isSep && it.eff.checked !== undefined
                Accessible.checked: !it.isSep && it.eff.checked === true
                Accessible.focusable: !it.isSep && !it.off
                Accessible.focused: it.keySel
                Accessible.onPressAction: if (!it.isSep && !it.off) menuPop.activate(it.index)
                onHoverEntered: { menuPop.sel = it.index; menuPop.kbNav = false; }
                onClicked: menuPop.activate(it.index)
            }
        }
    }
}
