import QtQuick
import QtQuick.Window

Item {
    id: root

    default property alias content: surface.data

    property string label: ""
    property string description: ""
    property bool fitContent: true
    property real contentWidth: flickView.width
    property real contentHeight: fitContent ? surface.height : 0
    property bool interactive: true
    property bool showScrollBar: true
    property bool scrollBarAlwaysVisible: false
    property bool compactScrollBar: false
    property string scrollBarMaterial: "liquid"
    property bool feather: false
    property real topInset: 0
    property real featherHold: 51
    property real featherDepth: 16
    property real featherRadiusScale: 1.4
    property real featherBlurMax: 48

    readonly property Flickable flickable: flickView
    property alias contentY: flickView.contentY
    property alias moving: flickView.moving
    readonly property bool scrolled: contentY > 0.5

    Accessible.role: Accessible.Pane
    Accessible.name: label !== "" ? label : "Scroll area"
    Accessible.description: description

    function isInside(item) {
        var cur = item;
        while (cur) {
            if (cur === surface)
                return true;
            cur = cur.parent;
        }
        return false;
    }

    function ensureVisible(item) {
        if (!item || !isInside(item))
            return;
        var pos = item.mapToItem(surface, 0, 0);
        var topY = pos.y;
        var bottomY = pos.y + item.height;
        var viewTop = flickView.contentY + root.topInset;
        var viewBottom = flickView.contentY + flickView.height;
        var maxY = Math.max(0, flickView.contentHeight - flickView.height);
        var pad = 8;
        if (topY - pad < viewTop)
            flickView.contentY = Math.max(0, topY - root.topInset - pad);
        else if (bottomY + pad > viewBottom)
            flickView.contentY = Math.min(maxY, bottomY + pad - flickView.height);
    }

    function scrollBy(dy) {
        var maxY = Math.max(0, flickView.contentHeight - flickView.height);
        flickView.contentY = Math.max(0, Math.min(maxY, flickView.contentY + dy));
    }

    Connections {
        target: root.Window.window
        function onActiveFocusItemChanged() {
            var w = root.Window.window;
            if (w && w.activeFocusItem)
                root.ensureVisible(w.activeFocusItem);
        }
    }

    Flickable {
        id: flickView
        anchors.fill: parent
        clip: true
        interactive: root.interactive
        flickableDirection: Flickable.VerticalFlick
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: root.contentWidth
        contentHeight: root.contentHeight

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Up) {
                root.scrollBy(-40);
                event.accepted = true;
            } else if (event.key === Qt.Key_Down) {
                root.scrollBy(40);
                event.accepted = true;
            } else if (event.key === Qt.Key_PageUp) {
                root.scrollBy(-0.9 * flickView.height);
                event.accepted = true;
            } else if (event.key === Qt.Key_PageDown) {
                root.scrollBy(0.9 * flickView.height);
                event.accepted = true;
            }
        }

        Item {
            id: surface
            width: root.contentWidth
            height: childrenRect.height
        }
    }

    FeatherBlur {
        anchors.fill: parent
        z: 1
        target: root.feather ? flickView : null
        topHold: root.featherHold
        topDepth: root.featherDepth
        radiusScale: root.featherRadiusScale
        blurMax: root.featherBlurMax
        topAmount: Math.max(0, Math.min(1, root.contentY / 18))
    }

    LiquidScrollBar {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: root.topInset
        anchors.bottom: parent.bottom
        z: 2
        flick: root.showScrollBar ? flickView : null
        material: root.scrollBarMaterial
        dark: Theme.dark
        alwaysVisible: root.scrollBarAlwaysVisible
        compact: root.compactScrollBar
    }
}
