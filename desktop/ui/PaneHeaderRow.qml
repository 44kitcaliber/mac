import QtQuick

Item {
    id: r
    property string title: ""
    property string description: ""
    property string wg: ""
    property string kind: ""
    property color c1: Theme.glyph.c1
    property color c2: Theme.glyph.c2
    property bool showDivider: y > 0.5
    default property alias control: chrome.control

    width: parent ? parent.width : 0
    height: Math.max(tile.y + tile.height, 12 + chrome.textHeight) + 12

    Accessible.role: Accessible.Grouping
    Accessible.name: r.title
    Accessible.description: r.description.replace(/<[^>]*>/g, "")

    Glyph {
        id: tile
        x: Theme.control.inset
        y: 12
        width: 26; height: 26
        radius: 7
        wg: r.wg
        kind: r.kind
        c1: r.c1
        c2: r.c2
    }

    SettingRowChrome {
        id: chrome
        showDivider: r.showDivider
        title: r.title
        subtitle: r.description
        textX: 47
        textY: 12
        centerText: false
        textSpacing: 3
        styledSubtitle: true
        subtitleLineHeight: 1.2
        centerSlot: false
        slotY: Math.max(6, 20 - slotHeight / 2)
    }
}
