// Offscreen smoke for DockFolderStack, run by dock-folder-stack.test.sh.
// The stack sits in an item whose visibility follows stack.active, as its layer surface does in
// DockWindow: binding that to the stack's own visible hid it for good after the first close.
import QtQuick
import "DockStackFan.js" as Fan

Item {
    id: root
    width: 1920
    height: 1080
    property var failures: []
    property int checks: 0
    function eq(a, b, m) { checks++; if (a !== b) failures.push(m + " | expected " + b + " | got " + a); }
    function near(a, b, m) { checks++; if (Math.abs(Number(a) - Number(b)) > 1e-6) failures.push(m + " | expected " + b + " | got " + a); }

    // DockWindow's stack state: the stack shows while a folder is the open stack item.
    property var stackItem: null

    QtObject {
        id: host
        property bool darkMode: true
        property string fontFamily: "Sans"
        property string opened: ""
        property int loads: 0
        function fontForWeight(w, f) { return f; }
        function iconSrc(icon, px) { return ""; }
        function loadStack(p, keep) { loads++; }
        function openStackEntry(e) { opened = e.path; }
        function stackEntryMenu(e) { return []; }
    }

    // The tile the fan hangs from: Dock and Row offsets plus a cell with a drag/pin translation.
    Item {
        id: dockMock
        x: 600
        Item {
            id: rowMock
            x: 10
            Item {
                id: cellMock
                property real dx: 0
                property real pinShift: 0
                x: 300
                width: 61
            }
        }
    }

    Item {
        id: surface
        anchors.fill: parent
        visible: stack.active

        DockFolderStack {
            id: stack
            anchors.fill: parent
            host: host
            folder: "/d"
            files: [{ name: "a.txt", path: "/d/a.txt", isDir: false, icon: "text-x-generic" },
                    { name: "b.txt", path: "/d/b.txt", isDir: false, icon: "text-x-generic" }]
            anchorX: Fan.tileCenterX(dockMock.x, rowMock.x, cellMock)
            anchorY: 990
            workTop: 30
            shown: root.stackItem !== null
            onClose: root.stackItem = null
        }
    }

    property int step: 0
    Timer {
        interval: 700
        repeat: true
        running: true
        onTriggered: {
            root.step++;
            switch (root.step) {
            case 1:
                root.eq(stack.active, false, "closed at start");
                root.eq(surface.visible, false, "surface hidden at start");
                root.stackItem = { key: "folder:/d" };
                root.eq(surface.visible, true, "first open shows the surface");
                root.eq(stack.visible, true, "first open shows the fan");
                break;
            case 2:
                root.eq(stack.settled, true, "the open fan settles");
                // A click on a file opens it and closes the stack.
                stack.activate(0);
                root.eq(host.opened, "/d/a.txt", "the clicked file opens");
                root.eq(root.stackItem, null, "opening a file closes the stack");
                root.eq(stack.closing, true, "the fan collapses");
                break;
            case 3:
                root.eq(stack.closing, false, "the collapse ends");
                root.eq(stack.active, false, "the closed stack is inactive");
                root.eq(surface.visible, false, "the surface hides after the collapse");
                // Clicking the folder tile again.
                root.stackItem = { key: "folder:/d" };
                root.eq(surface.visible, true, "reopen shows the surface again");
                root.eq(stack.visible, true, "reopen shows the fan again");
                root.eq(stack.closing, false, "reopen is not closing");
                break;
            case 4:
                root.eq(stack.settled, true, "the reopened fan settles");
                root.eq(stack.hitAt(Fan.center(0, stack.anchorX, stack.anchorY, stack.curveK).x, Fan.center(0, stack.anchorX, stack.anchorY, stack.curveK).y), 0,
                        "the reopened fan takes clicks on its first file");
                // Close, then reopen in the middle of the collapse.
                root.stackItem = null;
                reopenSoon.start();
                break;
            case 5:
                root.eq(stack.active, true, "a reopen mid-collapse keeps the stack active");
                root.eq(stack.closing, false, "a reopen mid-collapse cancels the collapse");
                root.eq(stack.settled, true, "a reopen mid-collapse settles open");
                root.eq(surface.visible, true, "a reopen mid-collapse keeps the surface");
                // The fan follows its tile when magnification widens and shifts it.
                root.near(stack.anchorX, 600 + 10 + 300 + 30.5, "anchor is the tile centre");
                cellMock.x = 340;
                cellMock.width = 92;
                root.near(stack.anchorX, 600 + 10 + 340 + 46, "anchor follows the tile's x and width");
                dockMock.x = 560;
                cellMock.pinShift = 12;
                root.near(stack.anchorX, 560 + 10 + 340 + 12 + 46, "anchor follows the Dock and the pin gap");
                var c = Fan.center(1, stack.anchorX, stack.anchorY, stack.curveK);
                root.eq(stack.hitAt(c.x, c.y), 1, "hit testing follows the moved anchor");
                break;
            default:
                running = false;
                for (var i = 0; i < root.failures.length; i++) console.log("FAIL " + root.failures[i]);
                console.log("dock-folder-stack: " + root.checks + " checks");
                console.log("dock-folder-stack: done");
                Qt.quit();
            }
        }
    }
    Timer {
        id: reopenSoon
        interval: 50
        onTriggered: root.stackItem = { key: "folder:/d" }
    }
}
