import QtQuick

Text {
    id: root

    property bool header: false
    property bool title: false
    property bool secondary: true

    width: parent ? parent.width : 0
    leftPadding: header ? Theme.control.inset : 4
    topPadding: 0
    wrapMode: Text.WordWrap
    color: secondary && !title && !header ? Theme.colors.text2 : Theme.colors.text
    font.family: Theme.fontForWeight((title || header) ? Font.DemiBold : Font.Normal)
    font.pixelSize: title ? Theme.type.title : (header ? Theme.type.body : Theme.type.footnote)
    font.weight: (title || header) ? Font.DemiBold : Font.Normal
    linkColor: Theme.accent
    onLinkActivated: (link) => Qt.openUrlExternally(link)
    Accessible.role: header || title ? Accessible.Heading : Accessible.StaticText
}
