import QtQuick

GlassSwitch {
    id: root

    property string label: ""
    property string description: ""
    property bool large: false

    implicitWidth: large ? 44 : 36
    implicitHeight: large ? 20 : 16
    knobAspect: 1.75

    accentColor: Theme.accent
    offColor: Theme.colors.switchOff
    knobColor: Theme.colors.knob
    dark: Theme.dark
    baseColor: Theme.colors.card
    glass: Theme.glassEnabled

    Accessible.role: Accessible.CheckBox
    Accessible.name: label !== "" ? label : "Toggle"
    Accessible.description: description
    Accessible.onPressAction: forceActiveFocus()
}
