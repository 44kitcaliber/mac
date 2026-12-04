import QtQuick
import "I18n.js" as I18n

Item {
    id: menu

    required property var st
    required property var glassSrc
    required property Item glassFrame
    required property real u
    required property string fontFamily

    signal closed()
    signal pickOtherUser()

    width: 214 * u
    height: col.implicitHeight + 16 * u

    component MenuRow: Item {
        id: rowItem
        property string label: ""
        property string leadingIcon: ""
        property bool checked: false
        property bool bold: false
        property bool armed: false
        signal activated()

        width: col.width
        height: 30 * menu.u

        Rectangle {
            anchors.fill: parent
            radius: 8 * menu.u
            color: rowItem.armed
                ? Qt.rgba(1, 0.30, 0.26, 0.42)
                : (rowMa.containsMouse ? Qt.rgba(1, 1, 1, 0.18) : "transparent")
        }

        Row {
            anchors.fill: parent
            anchors.leftMargin: 10 * menu.u
            anchors.rightMargin: 10 * menu.u
            spacing: 8 * menu.u

            Glyph {
                visible: rowItem.leadingIcon !== ""
                kind: rowItem.leadingIcon
                width: 14 * menu.u
                height: width
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                text: rowItem.label
                color: rowItem.armed ? "#ffd6d2" : "white"
                font.family: menu.fontFamily
                font.pixelSize: 12.5 * menu.u
                font.weight: (rowItem.bold || rowItem.armed) ? Font.DemiBold : Font.Normal
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                    - (rowItem.leadingIcon !== "" ? 22 * menu.u : 0)
                    - (rowItem.checked ? 22 * menu.u : 0)
                elide: Text.ElideRight
            }

            Glyph {
                visible: rowItem.checked
                kind: "check"
                width: 13 * menu.u
                height: width
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        MouseArea {
            id: rowMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: rowItem.activated()
        }
    }

    component Divider: Rectangle {
        width: col.width - 12 * menu.u
        height: 1
        anchors.horizontalCenter: parent.horizontalCenter
        color: Qt.rgba(1, 1, 1, 0.14)
    }

    Glass {
        anchors.fill: parent
        src: menu.glassSrc
        frame: menu.glassFrame
        cornerR: 16 * menu.u
        thickness: 18
        uiScale: menu.u
        tint: 0.48
        rim: 0.5
        shadowAmt: 0.55
        dark: menu.st.darkMode
    }

    Column {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.margins: 8 * menu.u
        spacing: 2 * menu.u

        Text {
            visible: menu.st.sessions.length > 0
            leftPadding: 10 * menu.u
            topPadding: 2 * menu.u
            bottomPadding: 2 * menu.u
            text: I18n.tr("Session")
            color: Qt.rgba(1, 1, 1, 0.52)
            font.family: menu.fontFamily
            font.pixelSize: 11 * menu.u
            font.weight: Font.DemiBold
        }

        Repeater {
            model: menu.st.sessions
            delegate: MenuRow {
                required property var modelData
                required property int index
                readonly property bool isActive: menu.st.sessionIndex === index
                label: modelData.name
                checked: isActive
                bold: isActive
                onActivated: {
                    menu.st.selectSession(index);
                    menu.closed();
                }
            }
        }

        Divider { visible: menu.st.sessions.length > 0 }

        MenuRow {
            leadingIcon: "user"
            label: menu.st.customUserMode && menu.st.users.length > 0
                ? menu.st.users[0].displayName
                : I18n.tr("Other…")
            onActivated: menu.pickOtherUser()
        }

        Divider { visible: menu.st.config.allowPowerActions }

        Repeater {
            model: menu.st.config.allowPowerActions ? [
                { id: "suspend", icon: "sleep", label: "Sleep" },
                { id: "reboot", icon: "restart", label: "Restart" },
                { id: "poweroff", icon: "shutdown", label: "Shut Down" }
            ] : []
            delegate: MenuRow {
                required property var modelData
                leadingIcon: modelData.icon
                armed: menu.st.pendingPowerAction === modelData.id
                label: armed ? I18n.tr("Confirm") + " " + I18n.tr(modelData.label) : I18n.tr(modelData.label)
                onActivated: menu.st.requestPower(modelData.id)
            }
        }
    }
}
