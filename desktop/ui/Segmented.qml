import QtQuick

GlassSegmented {
    id: root

    property string label: ""
    property string description: ""
    property alias currentIndex: root.current

    signal activated(int index)

    dark: Theme.dark
    textColor: Theme.colors.text
    fontFamily: Theme.fontFamily
    fontSize: Theme.type.footnote
    trackColor: Theme.colors.ctrl
    pillColor: Theme.colors.ctrlSel
    baseColor: Theme.colors.card
    glass: Theme.glassEnabled

    onPicked: index => activated(index)

    Accessible.role: Accessible.Grouping
    Accessible.name: label !== "" ? label : "Options"
    Accessible.description: description
}
