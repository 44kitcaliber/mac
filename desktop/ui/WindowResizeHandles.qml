pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: root

    property int edgeSize: 6
    property int cornerSize: 12

    signal resizeStarted(int edges, point p)
    signal resizeFinished(point p)

    component Grip: MouseArea {
        required property int edges
        preventStealing: true
        onPressed: function(m) {
            root.resizeStarted(edges, mapToItem(null, m.x, m.y));
        }
        onReleased: function(m) {
            root.resizeFinished(mapToItem(null, m.x, m.y));
        }
    }

    Grip {
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            leftMargin: root.cornerSize
            rightMargin: root.cornerSize
        }
        height: root.edgeSize
        z: 1000
        edges: Qt.TopEdge
        cursorShape: Qt.SizeVerCursor
    }

    Grip {
        anchors {
            bottom: parent.bottom
            left: parent.left
            right: parent.right
            leftMargin: root.cornerSize
            rightMargin: root.cornerSize
        }
        height: root.edgeSize
        z: 1000
        edges: Qt.BottomEdge
        cursorShape: Qt.SizeVerCursor
    }

    Grip {
        anchors {
            left: parent.left
            top: parent.top
            bottom: parent.bottom
            topMargin: root.cornerSize
            bottomMargin: root.cornerSize
        }
        width: root.edgeSize
        z: 1000
        edges: Qt.LeftEdge
        cursorShape: Qt.SizeHorCursor
    }

    Grip {
        anchors {
            right: parent.right
            top: parent.top
            bottom: parent.bottom
            topMargin: root.cornerSize
            bottomMargin: root.cornerSize
        }
        width: root.edgeSize
        z: 1000
        edges: Qt.RightEdge
        cursorShape: Qt.SizeHorCursor
    }

    Grip {
        anchors {
            top: parent.top
            left: parent.left
        }
        width: root.cornerSize
        height: root.cornerSize
        z: 1001
        edges: Qt.TopEdge | Qt.LeftEdge
        cursorShape: Qt.SizeFDiagCursor
    }

    Grip {
        anchors {
            top: parent.top
            right: parent.right
        }
        width: root.cornerSize
        height: root.cornerSize
        z: 1001
        edges: Qt.TopEdge | Qt.RightEdge
        cursorShape: Qt.SizeBDiagCursor
    }

    Grip {
        anchors {
            bottom: parent.bottom
            left: parent.left
        }
        width: root.cornerSize
        height: root.cornerSize
        z: 1001
        edges: Qt.BottomEdge | Qt.LeftEdge
        cursorShape: Qt.SizeBDiagCursor
    }

    Grip {
        anchors {
            bottom: parent.bottom
            right: parent.right
        }
        width: root.cornerSize
        height: root.cornerSize
        z: 1001
        edges: Qt.BottomEdge | Qt.RightEdge
        cursorShape: Qt.SizeFDiagCursor
    }
}
