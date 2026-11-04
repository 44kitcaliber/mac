import QtQuick

Item {
    id: root

    property alias text: input.text
    property string placeholder: "Search"
    property string description: ""
    readonly property bool focused: input.activeFocus

    signal cleared()

    implicitWidth: 220
    implicitHeight: 30

    Accessible.role: Accessible.EditableText
    Accessible.name: placeholder !== "" ? placeholder : "Search"
    Accessible.description: description
    Accessible.editable: true
    Accessible.searchEdit: true
    Accessible.focusable: true
    Accessible.focused: focused
    Accessible.onPressAction: input.forceActiveFocus()

    function clear() {
        if (input.text === "")
            return;
        input.text = "";
        root.cleared();
    }

    Rectangle {
        id: background
        anchors.fill: parent
        radius: height / 2
        color: Theme.colors.search
        border.width: 1
        border.color: Theme.colors.buttonBorder
        antialiasing: true
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.IBeamCursor
        onClicked: input.forceActiveFocus()
    }

    WGlyph {
        id: searchIcon
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 14
        height: 14
        kind: "search"
        color: Theme.colors.text2
        Accessible.ignored: true
    }

    TextInput {
        id: input
        anchors.left: searchIcon.right
        anchors.leftMargin: 6
        anchors.right: clearBtn.visible ? clearBtn.left : parent.right
        anchors.rightMargin: clearBtn.visible ? 4 : 10
        height: parent.height
        verticalAlignment: TextInput.AlignVCenter
        activeFocusOnTab: true
        selectByMouse: true
        clip: true
        color: Theme.colors.text
        selectionColor: Theme.accent
        selectedTextColor: Theme.colors.onAccent
        font.family: Theme.fontForWeight(Font.Normal)
        font.pixelSize: Theme.type.body
        Accessible.ignored: true

        Keys.onEscapePressed: function(event) {
            if (root.text !== "")
                root.clear();
            else
                event.accepted = false;
        }
    }

    Text {
        anchors.left: input.left
        anchors.right: input.right
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text.length === 0
        text: root.placeholder
        color: Theme.colors.text3
        font: input.font
        elide: Text.ElideRight
        Accessible.ignored: true
    }

    Rectangle {
        id: clearBtn
        visible: input.text.length > 0
        anchors.right: parent.right
        anchors.rightMargin: 7
        anchors.verticalCenter: parent.verticalCenter
        width: 16
        height: 16
        radius: 8
        color: clearMouse.pressed ? Theme.colors.buttonPressed : (clearMouse.containsMouse ? Theme.colors.hover : Theme.colors.ctrl)
        antialiasing: true

        Accessible.role: Accessible.Button
        Accessible.name: "Clear search"
        Accessible.onPressAction: {
            root.clear();
            input.forceActiveFocus();
        }

        Text {
            anchors.centerIn: parent
            text: "\u00D7"
            color: clearMouse.containsMouse ? Theme.colors.text : Theme.colors.text2
            font.family: Theme.fontForWeight(Font.Medium)
            font.pixelSize: Theme.type.footnote
            Accessible.ignored: true
        }

        MouseArea {
            id: clearMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.clear();
                input.forceActiveFocus();
            }
        }
    }

    FocusRing {
        target: input
        radius: root.height / 2
    }
}
