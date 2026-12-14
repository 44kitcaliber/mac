import QtQuick
import UI

// Shared scroll host for Settings pages; title/description feed ScrollArea accessibility and hub hero cards.
Item {
    id: page

    property string title: ""
    property string description: ""
    property var ctx: null
    property var route: null
    property var routeProps: ({})
    // Matches the floating toolbar height so content scrolls behind it with blur.
    property real topInset: 51
    readonly property real maxContentWidth: 660
    property real contentWidth: Math.max(0, Math.min(scroll.width - 40, maxContentWidth))
    property bool hero: false
    property string heroGlyph: ""
    property string heroWg: ""
    property color heroColor1: Theme.glyph.c1
    property color heroColor2: Theme.glyph.c2
    property string helpLabel: ""
    property string helpUrl: ""
    property bool showHelp: helpLabel !== "" || helpUrl !== ""
    property alias footerLeft: footerLeftRow.data
    property alias footerRight: footerRightRow.data
    default property alias content: body.data
    // Replaces the page body with a centred empty state (a missing adapter, for example).
    property bool unavailable: false
    property string unavailableWg: ""
    property string unavailableTitle: ""
    property string unavailableSubtitle: ""

    signal helpClicked()

    width: parent ? parent.width : 0
    height: parent ? parent.height : 0

    function scrollToTop() { scroll.contentY = 0; }

    ScrollArea {
        id: scroll
        anchors.fill: parent
        label: page.title
        description: page.description
        contentWidth: scroll.width
        contentHeight: Math.max(scroll.height, contentCol.y + contentCol.height + 20)
        topInset: page.topInset
        feather: true
        featherHold: page.topInset
        featherDepth: 14

        Column {
            id: contentCol
            x: Math.max(20, Math.round((scroll.width - width) / 2))
            y: page.topInset + 12
            width: page.contentWidth
            spacing: 10

            Card {
                visible: page.hero
                padding: 24
                Column {
                    width: parent.width
                    spacing: 8

                    Glyph {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 48
                        height: 48
                        kind: page.heroGlyph
                        wg: page.heroWg
                        c1: page.heroColor1
                        c2: page.heroColor2
                    }
                    Label {
                        width: parent.width
                        title: true
                        horizontalAlignment: Text.AlignHCenter
                        text: page.title
                        leftPadding: 0
                        font.pixelSize: 22
                        font.family: Theme.fontForWeight(Font.Bold)
                        font.weight: Font.Bold
                    }
                    Label {
                        visible: page.description !== ""
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: page.description
                        leftPadding: 0
                        font.pixelSize: Theme.type.body
                    }
                }
            }

            Item {
                visible: page.unavailable
                width: parent.width
                height: Math.max(320, scroll.height - contentCol.y - 80)

                Column {
                    anchors.centerIn: parent
                    width: parent.width
                    spacing: 10

                    Glyph {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 96
                        height: 96
                        opacity: 0.5
                        wg: page.unavailableWg
                        c1: Theme.colors.text2
                        c2: Theme.colors.text2
                    }
                    Label {
                        width: parent.width
                        title: true
                        horizontalAlignment: Text.AlignHCenter
                        text: page.unavailableTitle
                        leftPadding: 0
                        font.pixelSize: 24
                        font.family: Theme.fontForWeight(Font.Bold)
                        font.weight: Font.Bold
                    }
                    Label {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: page.unavailableSubtitle
                        leftPadding: 0
                        font.pixelSize: Theme.type.body
                    }
                }
            }

            Column {
                id: body
                visible: !page.unavailable
                width: parent.width
                spacing: 10
            }

            Item {
                id: footerBar
                visible: page.showHelp || footerLeftRow.children.length > 0 || footerRightRow.children.length > 0
                width: parent.width
                height: Math.max(Theme.control.helpButton + 8, footerLeftRow.implicitHeight, footerRightRow.implicitHeight)

                Row {
                    id: footerLeftRow
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    spacing: 8
                }
                Row {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    spacing: 8

                    Row {
                        id: footerRightRow
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8
                    }
                    HelpButton {
                        visible: page.showHelp
                        anchors.verticalCenter: parent.verticalCenter
                        label: page.helpLabel !== "" ? page.helpLabel : "Help"
                        url: page.helpUrl
                        onClicked: page.helpClicked()
                    }
                }
            }
        }
    }
}
