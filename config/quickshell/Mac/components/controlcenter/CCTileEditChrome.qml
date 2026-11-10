import QtQuick

Item {
    id: chrome

    property bool dark: false
    property bool resizable: false

    signal removeClicked
    signal resizeClicked

    anchors.fill: parent
    z: 22

    Rectangle {
        x: -3
        y: -3
        width: 20
        height: 20
        radius: 10
        color: removeMa.pressed
            ? (chrome.dark ? Qt.rgba(0.85, 0.85, 0.88, 0.95) : Qt.rgba(0.72, 0.72, 0.76, 0.95))
            : (chrome.dark ? Qt.rgba(0.76, 0.76, 0.80, 0.90) : Qt.rgba(0.86, 0.86, 0.90, 0.95))
        border.width: 0.8
        border.color: chrome.dark ? Qt.rgba(1, 1, 1, 0.35) : Qt.rgba(0, 0, 0, 0.14)

        Rectangle {
            anchors.centerIn: parent
            width: 9
            height: 2
            radius: 1
            color: "#1C1C1E"
        }

        MouseArea {
            id: removeMa
            anchors.fill: parent
            anchors.margins: -3
            cursorShape: Qt.PointingHandCursor
            onClicked: chrome.removeClicked()
        }
    }

    Item {
        visible: chrome.resizable
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 2
        anchors.bottomMargin: 2
        width: 24
        height: 24

        Canvas {
            id: resizeArc
            anchors.fill: parent
            antialiasing: true
            property bool hov: resizeMa.containsMouse
            onHovChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                ctx.strokeStyle = hov ? "rgba(255,255,255,0.95)" : "rgba(255,255,255,0.62)";
                ctx.lineWidth = 2.6;
                ctx.lineCap = "round";
                ctx.beginPath();
                ctx.arc(4, 4, 15, 0.14 * Math.PI, 0.36 * Math.PI);
                ctx.stroke();
            }
        }

        MouseArea {
            id: resizeMa
            anchors.fill: parent
            anchors.margins: -4
            hoverEnabled: true
            cursorShape: Qt.SizeFDiagCursor
            onClicked: chrome.resizeClicked()
        }
    }
}
