import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Effects

QQC.Popup {
    id: sh
    property string title: ""
    property string primaryText: "Done"
    property string primaryVariant: "primary"
    property bool primaryEnabled: true
    property string secondaryText: ""
    property string leftText: ""
    property string leftVariant: "secondary"
    property bool autoClose: true
    property bool dismissible: true
    property bool fullBleed: false
    property real sheetWidth: 500
    property real sheetHeight: 0
    default property alias content: body.data
    signal accepted()
    signal rejected()
    signal leftClicked()

    // Escape / click outside close the Popup without a button: that is rejected().
    property bool _handled: false
    function accept() { sh._handled = true; sh.accepted(); if (sh.autoClose) sh.close(); }
    function reject() { sh._handled = true; sh.rejected(); if (sh.autoClose) sh.close(); }
    onAboutToShow: sh._handled = false
    onClosed: if (!sh._handled) sh.rejected()

    parent: QQC.Overlay.overlay
    modal: true
    dim: true
    focus: true
    padding: 0
    closePolicy: sh.dismissible ? (QQC.Popup.CloseOnEscape | QQC.Popup.CloseOnPressOutside) : QQC.Popup.NoAutoClose

    width: Math.min(sh.sheetWidth, (parent ? parent.width : sh.sheetWidth) - 40)
    height: Math.min(frame.implicitHeight, (parent ? parent.height : frame.implicitHeight) - 40)
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.round((parent.height - height) / 2) : 0

    QQC.Overlay.modal: Rectangle { color: Qt.rgba(0, 0, 0, Theme.dark ? 0.35 : 0.18) }

    enter: Transition {
        ParallelAnimation {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.base; easing.type: Easing.OutCubic }
            NumberAnimation { property: "scale"; from: 0.96; to: 1; duration: Theme.slow; easing.type: Easing.OutQuint }
        }
    }
    exit: Transition {
        NumberAnimation { property: "opacity"; to: 0; duration: Theme.fast; easing.type: Easing.OutCubic }
    }

    background: Item {
        RectangularShadow { anchors.fill: parent; radius: 24; blur: 40; offset.y: 12; color: Qt.rgba(0, 0, 0, 0.45); cached: false }
        Rectangle {
            anchors.fill: parent
            radius: 24
            color: Theme.colors.sheet
            border.width: 1
            border.color: Theme.dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.12)
        }
    }

    contentItem: Item {
        id: frame
        implicitHeight: sh.fullBleed
            ? (sh.sheetHeight > 0 ? sh.sheetHeight : body.implicitHeight)
            : (flick.contentHeight + bar.height)
        Accessible.role: Accessible.Dialog
        Accessible.name: sh.title

        Flickable {
            id: flick
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: sh.fullBleed ? parent.bottom : bar.top
            clip: sh.fullBleed || contentHeight > height
            interactive: !sh.fullBleed && contentHeight > height
            contentHeight: sh.fullBleed ? height : (col.height + 40)
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: col
                x: sh.fullBleed ? 0 : 20
                y: sh.fullBleed ? 0 : 20
                width: sh.fullBleed ? flick.width : (flick.width - 40)
                height: sh.fullBleed ? flick.height : implicitHeight
                spacing: sh.fullBleed ? 0 : 10
                Label {
                    visible: !sh.fullBleed && sh.title !== ""
                    header: true
                    text: sh.title
                }
                Column {
                    id: body
                    width: parent.width
                    height: sh.fullBleed ? parent.height : implicitHeight
                    spacing: sh.fullBleed ? 0 : 10
                }
            }
        }

        Item {
            id: bar
            visible: !sh.fullBleed
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 64
            Rectangle {
                width: parent.width; height: 1
                color: Theme.dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.08)
            }
            Button {
                visible: sh.leftText !== ""
                x: 20
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(implicitWidth, 76)
                text: sh.leftText
                variant: sh.leftVariant
                onClicked: sh.leftClicked()
            }
            Row {
                anchors.right: parent.right
                anchors.rightMargin: 20
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                Button {
                    visible: sh.secondaryText !== ""
                    width: Math.max(implicitWidth, 64)
                    text: sh.secondaryText
                    onClicked: sh.reject()
                }
                Button {
                    visible: sh.primaryText !== ""
                    enabled: sh.primaryEnabled
                    width: Math.max(implicitWidth, 64)
                    text: sh.primaryText
                    variant: sh.primaryVariant
                    onClicked: sh.accept()
                }
            }
        }
    }
}
