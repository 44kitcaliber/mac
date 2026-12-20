import QtQuick

// The Help search's "show me": opens the real menu path to a result without moving keyboard
// focus out of the search field, marks the item and its parents with the grey pill and, with the
// Tahoe pointer source, has BarWindow point at the item. `showcase` is { path: [top, ..., leaf], titleX, pointer }.
Item {
    id: sc

    required property var host
    required property var panel
    required property var barPal
    property var showcase: null
    // The Help menu (AppMenuPopover level 0); its rect is kept clear of marked rows and the pointer.
    property var helpMenu: null
    readonly property var helpRect: helpMenu && helpMenu.visible
        ? { x: helpMenu.x, y: helpMenu.y, w: helpMenu.width * host.barPopupScale, h: helpMenu.height * host.barPopupScale } : null
    readonly property var path: showcase ? showcase.path : []
    readonly property var menus: [m0, m1, m2, m3, m4, m5, m6]
    // For BarWindow's input mask.
    readonly property var m0Item: m0
    readonly property var m1Item: m1
    readonly property var m2Item: m2
    readonly property var m3Item: m3
    readonly property var m4Item: m4
    readonly property var m5Item: m5
    readonly property var m6Item: m6
    readonly property var target: path.length >= 2 && path.length - 2 < menus.length ? menus[path.length - 2] : null
    // Target menu with its marked row on screen: where the pointer goes (BarWindow draws it above
    // every menu, like Tahoe's level-1000 pointer window).
    readonly property bool pointing: !!showcase && showcase.pointer === true && !!target && target.shown && target.markIndex >= 0

    signal activate(var item)

    anchors.fill: parent
    // Behind the Help menu (z 10), which keeps the search field and results in front.
    z: 9

    function levelItem(i) { return i < path.length - 1 ? path[i] : null; }
    function markItem(i) { return i < path.length - 1 ? path[i + 1] : null; }

    component Level: ShowcaseMenu {
        host: sc.host
        panel: sc.panel
        barPal: sc.barPal
        menuItem: sc.levelItem(level)
        markItem: sc.markItem(level)
        isTarget: level === sc.path.length - 2
        titleX: sc.showcase ? sc.showcase.titleX : 0
        avoid: sc.helpRect
        onTargetActivated: sc.activate(markItem)
    }
    Level { id: m0; level: 0 }
    Level { id: m1; level: 1; parentMenu: m0 }
    Level { id: m2; level: 2; parentMenu: m1 }
    Level { id: m3; level: 3; parentMenu: m2 }
    Level { id: m4; level: 4; parentMenu: m3 }
    Level { id: m5; level: 5; parentMenu: m4 }
    Level { id: m6; level: 6; parentMenu: m5 }
}
