import QtQuick

Item {
    id: root

    property string value: String(Theme.accent)
    property bool valid: /^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(input.text)
    property string label: "Colour"
    property string description: ""
    readonly property bool focused: input.activeFocus

    signal editingFinished(string value)

    implicitWidth: 150
    implicitHeight: Theme.size.regular

    Accessible.role: Accessible.EditableText
    Accessible.name: label
    Accessible.description: description
    Accessible.editable: true
    Accessible.focusable: true
    Accessible.focused: focused
    Accessible.onPressAction: input.forceActiveFocus()

    function current() {
        return input.text;
    }

    // Typing breaks the declarative text binding, so mirror external value changes explicitly.
    onValueChanged: {
        if (input.text !== value)
            input.text = value;
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.colors.field
        radius: Theme.control.radius
        border.width: 1
        border.color: root.focused ? Theme.accent : Theme.colors.sep

        Rectangle {
            id: swatch
            width: 18
            height: 18
            radius: 4
            anchors.left: parent.left
            anchors.leftMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            color: root.valid ? input.text : "transparent"
            border.width: 1
            border.color: Theme.colors.sep
        }

        TextInput {
            id: input
            anchors.left: swatch.right
            anchors.leftMargin: 6
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: root.value
            color: root.valid ? Theme.colors.text : Theme.colors.danger
            verticalAlignment: TextInput.AlignVCenter
            activeFocusOnTab: true
            selectByMouse: true
            clip: true

            onEditingFinished: {
                if (root.valid)
                    root.editingFinished(text);
            }

            Keys.onReturnPressed: {
                if (root.valid)
                    root.editingFinished(text);
            }
        }
    }
}
