import QtQuick
import UI
import Lerp.Core
import ".."

Item {
    id: dctx
    required property var app
    required property real surfaceWidth
    required property real surfaceHeight
    required property string screenName

    property bool dark: true
    property var item: undefined
    readonly property bool open: item !== undefined
    property real prog: open ? 1 : 0
    visible: prog > 0.01
    z: 50

    property real menuScale: 1
    property real clickX: 0
    property real clickY: 0

    signal actionRequested(string actionKey, var targetItem, var selection)

    // dock.desktopMenuStyle: "lerp" keeps the original menu (scaled with the Dock labels);
    // "tahoe" draws it like the bar menus: MenuGlassChrome, MenuRow rows (24 px, 11 px separators,
    // the shared label inset), radius 12, 5 px padding, as wide as its longest row (190-380).
    property string menuStyle: "lerp"
    readonly property bool tahoe: menuStyle === "tahoe"
    property QtObject rowHost: QtObject {
        readonly property bool panelDarkMode: dctx.dark
        readonly property color accent: dctx.app.accent
        readonly property string menuLabelInset: Settings.bar && Settings.bar.menuLabelInset === "lerp" ? "lerp" : "tahoe"
    }
    readonly property string rowFont: Theme.fontForWeight(Font.Normal, dctx.app.fam)
    property real tahoeW: 190
    TextMetrics {
        id: tm
        font.family: dctx.rowFont
        font.pixelSize: 13
    }
    function measure(rows) {
        var w = 0;
        for (var i = 0; i < rows.length; i++) {
            var r = rows[i];
            if (r.t === "sep") continue;
            if (r.t === "colors") { w = Math.max(w, 9 + dctx.app.folderSwatches.length * 22); continue; }
            tm.text = r.t;
            w = Math.max(w, 32 + Math.ceil(tm.advanceWidth) + 12);
        }
        return Math.max(190, Math.min(380, w + 10));
    }

    readonly property real k: tahoe ? 1 : menuScale
    readonly property real radius: tahoe ? 12 : 14 * k
    readonly property real pad: tahoe ? 5 : Math.round(6 * k)
    width: tahoe ? tahoeW : Math.round(248 * k)
    height: col.height + 2 * pad

    MenuGlassChrome {
        visible: dctx.tahoe
        dark: dctx.dark
        glassTint: dctx.dark ? Math.max(GlassPolicy.opacity, 0.55) : GlassPolicy.opacity
    }

    LGlass {
        visible: !dctx.tahoe
        anchors.fill: parent
        dark: dctx.dark
        cornerR: dctx.radius
        tint: GlassPolicy.menuTint(GlassPolicy.opacity, dctx.dark)
        materialTint: GlassPolicy.menuMaterialTint(GlassPolicy.opacity, dctx.dark)
    }

    MenuBorder {
        z: 2
        visible: !dctx.tahoe && !Theme.glassCompositorRim
        cornerR: dctx.radius
        dark: dctx.dark
    }

    MouseArea {
        anchors.fill: parent
        z: 1
        acceptedButtons: Qt.AllButtons
    }

    readonly property string activeDirColor: {
        var sel = dctx.app.selectedItems();
        for (var i = 0; i < sel.length; i++) {
            if (sel[i].isDir) return dctx.app.folderColors[sel[i].path] || "";
        }
        return "";
    }

    function positionAt() {
        var W = surfaceWidth, H = surfaceHeight, n = screenName;
        var opts = [app.placeNear(width, height, clickX - width, clickY, n, W, H),
                    app.placeNear(width, height, clickX, clickY, n, W, H),
                    app.placeNear(width, height, clickX - width, clickY - height, n, W, H),
                    app.placeNear(width, height, clickX, clickY - height, n, W, H)];
        var r = opts[0];
        for (var i = 1; i < opts.length; i++) if (opts[i].score < r.score) r = opts[i];
        x = r.x; y = r.y;
    }

    // Snapshot rows on open so dismissing doesn't swap to the empty-desktop menu mid-fade.
    property var menuModel: []
    function buildModel(it) {
        var a = dctx.app, sel = a.selectedItems();
        var hasDir = sel.some(function (x) { return x.isDir; });
        if (!it) {
            return [
                { t: I18n.tr("New Folder"), k: "newfolder", ic: "folder" },
                { t: I18n.tr("Add Folder to Desktop\u2026"), k: "link", ic: "link" },
                { t: "sep" },
                { t: I18n.tr("Change Wallpaper\u2026"), k: "wallpaper", ic: "photo" },
                { t: I18n.tr("Desktop Settings\u2026"), k: "settings", ic: "gear" }
            ];
        }
        var single = a.selectionCount <= 1;
        var labelName = a.itemDisplayName(it);
        var shortName = labelName.length > 18 ? labelName.slice(0, 17) + "\u2026" : labelName;
        var compressLabel = single
            ? (I18n.tr("Compress") + " \u201C" + shortName + "\u201D")
            : (I18n.tr("Compress") + " " + sel.length + " " + I18n.tr("Items"));
        var m = [
            { t: I18n.tr("Open"), k: "open", ic: "openext" },
            { t: "sep" },
            { t: I18n.tr("Move to Trash"), k: "trash", ic: "trash" },
            { t: "sep" }
        ];
        if (single) m.push({ t: I18n.tr("Get Info"), k: "info", ic: "info" });
        if (single) m.push({ t: I18n.tr("Rename"), k: "rename", ic: "pencil" });
        m.push({ t: compressLabel, k: "compress", ic: "archive" });
        m.push({ t: I18n.tr("Duplicate"), k: "duplicate", ic: "duplicate" });
        m.push({ t: I18n.tr("Make Alias"), k: "alias", ic: "alias" });
        if (single) m.push({ t: I18n.tr("Quick Look"), k: "ql", ic: "eye" });
        m.push({ t: "sep" });
        m.push({ t: I18n.tr("Copy"), k: "copy", ic: "copy" });
        m.push({ t: I18n.tr("Share\u2026"), k: "share", ic: "share" });
        if (hasDir) {
            m.push({ t: "sep" });
            m.push({ t: "colors" });
            m.push({ t: I18n.tr("Customize Folder\u2026"), k: "glyph", ic: "tag" });
        }
        return m;
    }

    function show(it, mx, my) {
        menuModel = buildModel(it);
        if (tahoe) tahoeW = measure(menuModel);
        item = it;
        clickX = mx; clickY = my;
        Qt.callLater(function () { dctx.positionAt(); });
    }

    function run(k) {
        var a = dctx.app, it = dctx.item, sel = a.selectedItems();
        dctx.item = undefined;
        if (k.indexOf("color:") === 0) {
            var targetColor = k.substring(6), dirs = a.dirPaths(sel);
            var allSame = dirs.length > 0 && dirs.every(function (p) { return (a.folderColors[p] || "") === targetColor; });
            a.setFolderColor(dirs, allSame ? "none" : targetColor);
            return;
        }
        actionRequested(k, it, sel);
    }

    Column {
        id: col
        z: 3
        x: dctx.pad; y: dctx.pad; width: dctx.width - 2 * dctx.pad
        Repeater {
            model: dctx.menuModel
            delegate: Item {
                id: mrow
                required property var modelData
                readonly property bool sep: modelData.t === "sep"
                readonly property bool colors: modelData.t === "colors"
                width: parent.width
                height: dctx.tahoe ? (sep ? 11 : (colors ? 26 : 24))
                    : (sep ? Math.round(11 * dctx.k) : (colors ? Math.round(30 * dctx.k) : Math.round(26 * dctx.k)))

                MenuRow {
                    visible: dctx.tahoe && !mrow.colors
                    anchors.fill: parent
                    host: dctx.rowHost
                    barPal: null
                    fontFamily: dctx.rowFont
                    separator: mrow.sep
                    lead: true
                    desktopGlyph: mrow.modelData.ic || ""
                    label: mrow.sep ? "" : mrow.modelData.t
                    onClicked: dctx.run(mrow.modelData.k)
                }
                Rectangle {
                    visible: !dctx.tahoe && mrow.sep
                    anchors.verticalCenter: parent.verticalCenter
                    x: Math.round(8 * dctx.k); width: parent.width - Math.round(16 * dctx.k); height: 1
                    color: dctx.dark ? Qt.rgba(1, 1, 1, 0.13) : Qt.rgba(0, 0, 0, 0.12)
                }
                Rectangle {
                    visible: !dctx.tahoe && !mrow.sep && !mrow.colors && mMa.containsMouse
                    anchors.fill: parent
                    radius: Math.round(6 * dctx.k)
                    color: dctx.app.accent
                }
                Row {
                    visible: mrow.colors
                    x: dctx.tahoe ? 9 : Math.round(32 * dctx.k)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: dctx.tahoe ? 6 : Math.round(8 * dctx.k)
                    Repeater {
                        model: dctx.app.folderSwatches
                        delegate: DesktopColorDot {
                            required property var modelData
                            swatchColor: modelData.color
                            active: dctx.activeDirColor === modelData.name
                            dotSize: dctx.tahoe ? 16 : Math.round(18 * dctx.k)
                            glyphSize: dctx.tahoe ? 10 : Math.round(11 * dctx.k)
                            activeBorderAlpha: 0.85
                            onClicked: dctx.run("color:" + modelData.name)
                        }
                    }
                }
                DesktopGlyph {
                    visible: !dctx.tahoe && !mrow.sep && !mrow.colors && !!mrow.modelData.ic
                    x: Math.round(10 * dctx.k)
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.round(15 * dctx.k); height: width
                    kind: mrow.modelData.ic || ""
                    color: mMa.containsMouse ? "white"
                           : (dctx.dark ? Qt.rgba(1, 1, 1, 0.88) : Qt.rgba(0, 0, 0, 0.78))
                }
                Text {
                    visible: !dctx.tahoe && !mrow.sep && !mrow.colors
                    x: Math.round(33 * dctx.k)
                    width: parent.width - x - Math.round(10 * dctx.k)
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideRight
                    text: mrow.modelData.t
                    color: mMa.containsMouse ? "white"
                           : (dctx.dark ? Qt.rgba(1, 1, 1, 0.92) : Qt.rgba(0, 0, 0, 0.86))
                    font.family: dctx.app.fam; font.pixelSize: Math.max(9, Math.round(13 * dctx.k))
                    font.weight: Font.Normal
                }
                MouseArea {
                    id: mMa
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !dctx.tahoe && !mrow.sep && !mrow.colors
                    onClicked: dctx.run(mrow.modelData.k)
                }
            }
        }
    }
}
