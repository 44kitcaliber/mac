import QtQuick
import Quickshell

// Loads its child component on demand and keeps it mounted briefly after closing
// so exit fade animations can finish before tearing down QML and GL state.
Scope {
    id: root

    property bool wantOpen: false
    property int unloadMs: 400
    property bool keepAlive: false
    default property alias content: loader.component
    readonly property alias item: loader.item

    onWantOpenChanged: {
        if (wantOpen) {
            unloadTimer.stop();
            keepAlive = true;
        } else if (keepAlive) {
            unloadTimer.restart();
        }
    }

    Timer {
        id: unloadTimer
        interval: root.unloadMs
        onTriggered: root.keepAlive = false
    }

    LazyLoader {
        id: loader
        active: root.wantOpen || root.keepAlive
    }
}
