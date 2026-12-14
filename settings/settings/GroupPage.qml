import QtQuick
import UI
import Lerp.Core.I18n
import "SettingsRegistry.js" as Registry

// Renders a hub route's child pages grouped into cards by registry cluster.
Item {
    id: groupPage

    property var ctx: null
    property var route: null
    property var routeProps: ({})
    readonly property var rows: groupPage.route
        ? Registry.children(groupPage.route.id).filter(r => r.hidden !== true)
        : []

    readonly property var clusters: {
        var out = [], cur = null, key;
        for (var i = 0; i < groupPage.rows.length; i++) {
            var r = groupPage.rows[i];
            var k = r.cluster !== undefined ? r.cluster : 0;
            if (cur === null || k !== key) { cur = []; out.push(cur); key = k; }
            cur.push(r);
        }
        return out;
    }

    width: parent ? parent.width : 0
    height: parent ? parent.height : 0

    function open(id) {
        if (groupPage.ctx) groupPage.ctx.push(id);
    }

    onRouteChanged: pageBase.scrollToTop()

    PageBase {
        id: pageBase
        anchors.fill: parent
        ctx: groupPage.ctx
        route: groupPage.route
        routeProps: groupPage.routeProps
        title: groupPage.route ? I18n.tr(groupPage.route.title) : ""
        description: groupPage.route && groupPage.route.description ? I18n.tr(groupPage.route.description) : ""
        hero: true
        heroGlyph: groupPage.route ? (groupPage.route.glyph || "") : ""
        heroWg: groupPage.route ? (groupPage.route.wg || "") : ""
        heroColor1: groupPage.route && groupPage.route.c1 ? groupPage.route.c1 : Theme.glyph.c1
        heroColor2: groupPage.route && groupPage.route.c2 ? groupPage.route.c2 : Theme.glyph.c2

        // String cluster keys act as section headers above their card.
        Repeater {
            model: groupPage.clusters
            delegate: Section {
                id: clusterCard
                required property var modelData
                title: typeof modelData[0].cluster === "string" ? I18n.tr(modelData[0].cluster) : ""
                Repeater {
                    model: clusterCard.modelData
                    delegate: Field {
                        required property var modelData
                        title: I18n.tr(modelData.title)
                        chevron: true
                        onClicked: groupPage.open(modelData.id)
                        leading: Glyph {
                            width: 24
                            height: 24
                            kind: modelData.glyph || ""
                            wg: modelData.wg || ""
                            c1: modelData.c1
                            c2: modelData.c2
                        }
                    }
                }
            }
        }

        StatusRow {
            visible: groupPage.rows.length === 0
            width: parent.width
            title: I18n.tr("No pages available")
            subtitle: I18n.tr("No settings pages are registered in this section.")
        }
    }
}
