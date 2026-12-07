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
    function eq(a, b, m) {
        checks++;
        if (a !== b)
            failures.push(m + " | expected " + b + " | got " + a);
    }
    function near(a, b, m) {
        checks++;
        if (Math.abs(Number(a) - Number(b)) > 1e-6)
            failures.push(m + " | expected " + b + " | got " + a);
    }

    // DockWindow's stack state: the stack shows while a folder is the open stack item.
    property var stackItem: null
    function files(n) {
        var out = [];
        for (var i = 0; i < n; i++)
            out.push({
                name: "file " + i + ".txt",
                path: "/d/file " + i + ".txt",
                isDir: false,
                icon: "text-x-generic"
            });
        return out;
    }

    QtObject {
        id: host
        property bool darkMode: true
        property string fontFamily: "Sans"
        property color accent: "#0A84FF"
        property string opened: ""
        property int loads: 0
        function fontForWeight(w, f) {
            return f;
        }
        function iconSrc(icon, px) {
            return "";
        }
        function themeIconSrc(name, px) {
            return "";
        }
        function loadStack(p, keep) {
            loads++;
        }
        function openStackEntry(e) {
            opened = e.path;
        }
        function stackEntryMenu(e) {
            return [];
        }
    }

    // The tile the stack hangs from: Dock and Row offsets plus a cell with a drag/pin translation.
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
            files: root.files(2)
            anchorX: Fan.tileCenterX(dockMock.x, rowMock.x, cellMock)
            // 1080 px screen: 30 px menu bar, Dock top at 1010 (70 px Dock), tile top 8 px lower.
            dockTop: 1010
            tileTop: 1018
            workTop: 30
            shown: root.stackItem !== null
            onClose: root.stackItem = null
        }
    }

    function c(i) {
        return Fan.center(i, stack.anchorX, stack.fanY, stack.fanK);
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
                root.stackItem = {
                    key: "folder:/d"
                };
                root.eq(surface.visible, true, "first open shows the surface");
                root.eq(stack.visible, true, "first open shows the stack");
                root.eq(stack.view, "fan", "Automatic: two files fit a Fan");
                root.eq(stack.slotCount, 12, "a 1080 px screen gives 12 slots");
                break;
            case 2:
                root.eq(stack.settled, true, "the open fan settles");
                root.near(stack.p, 1, "the settled fan is in place");
                root.eq(stack.buttonLabel, "Open in Files", "a fitting folder ends in Open in Files");
                root.near(root.c(0).y, 1018 - 58, "item 0's centre is 58 above the tile top");
                // A click on a file opens it and closes the stack.
                stack.activate(0);
                root.eq(host.opened, "/d/file 0.txt", "the clicked file opens");
                root.eq(root.stackItem, null, "opening a file closes the stack");
                root.eq(stack.closing, true, "the fan collapses");
                break;
            case 3:
                root.eq(stack.closing, false, "the collapse ends");
                root.eq(stack.active, false, "the closed stack is inactive");
                root.eq(surface.visible, false, "the surface hides after the collapse");
                // Clicking the folder tile again.
                root.stackItem = {
                    key: "folder:/d"
                };
                root.eq(surface.visible, true, "reopen shows the surface again");
                root.eq(stack.visible, true, "reopen shows the stack again");
                root.eq(stack.closing, false, "reopen is not closing");
                break;
            case 4:
                root.eq(stack.settled, true, "the reopened fan settles");
                root.eq(stack.hitAt(root.c(0).x, root.c(0).y), 0, "the reopened fan takes clicks on its first file");
                // Close, then reopen in the middle of the collapse.
                root.stackItem = null;
                reopenSoon.start();
                break;
            case 5:
                root.eq(stack.active, true, "a reopen mid-collapse keeps the stack active");
                root.eq(stack.closing, false, "a reopen mid-collapse cancels the collapse");
                root.eq(stack.settled, true, "a reopen mid-collapse settles open");
                root.eq(surface.visible, true, "a reopen mid-collapse keeps the surface");
                // The stack follows its tile when magnification widens and shifts it.
                root.near(stack.anchorX, 600 + 10 + 300 + 30.5, "anchor is the tile centre");
                cellMock.x = 340;
                cellMock.width = 92;
                root.near(stack.anchorX, 600 + 10 + 340 + 46, "anchor follows the tile's x and width");
                dockMock.x = 560;
                cellMock.pinShift = 12;
                root.near(stack.anchorX, 560 + 10 + 340 + 12 + 46, "anchor follows the Dock and the pin gap");
                root.eq(stack.hitAt(root.c(1).x, root.c(1).y), 1, "hit testing follows the moved anchor");
                root.stackItem = null;
                break;
            case 6:
                // 24 files, Fan chosen: 11 files and "13 More in Files" in 12 slots.
                root.eq(stack.active, false, "closed before the Fan overflow check");
                stack.files = root.files(24);
                stack.viewAs = "fan";
                root.stackItem = {
                    key: "folder:/d"
                };
                root.eq(stack.view, "fan", "Fan is kept for 24 files when chosen");
                root.eq(stack.n, 11, "24 files show 11 in the Fan");
                root.eq(stack.buttonLabel, "13 More in Files", "the last slot counts the hidden files plus its own");
                root.eq(stack.widths.length, 12, "every slot has a measured label");
                root.stackItem = null;
                break;
            case 7:
                // Automatic with 24 files: a Grid of 5x5 cells of 128.
                stack.viewAs = "auto";
                root.stackItem = {
                    key: "folder:/d"
                };
                root.eq(stack.view, "grid", "Automatic: 24 files open as a Grid");
                root.eq(stack.gridSize.cols, 5, "5 columns");
                root.eq(stack.gridSize.rows, 5, "5 rows");
                root.eq(stack.gridSize.cell, 128, "128 px cells");
                root.eq(stack.n, 24, "the Grid shows every file");
                break;
            case 8:
                root.eq(stack.settled, true, "the Grid settles");
                // A click outside the panel closes the Grid.
                stack.activate(-1);
                root.eq(root.stackItem, null, "a click outside closes the Grid");
                break;
            case 9:
                root.eq(stack.active, false, "the Grid collapse ends");
                // A listing that arrives after the click: the stack waits, then picks its view once.
                stack.ready = false;
                stack.files = root.files(1);
                root.stackItem = {
                    key: "folder:/d"
                };
                root.eq(stack.waiting, true, "the stack waits for its listing");
                root.eq(stack.settled, false, "nothing opens before the listing");
                stack.ready = true;
                root.eq(stack.waiting, false, "the listing starts the open");
                root.eq(stack.view, "fan", "one file opens as a Fan");
                break;
            case 10:
                root.eq(stack.settled, true, "the late listing settles open");
                // A listing refresh while open never swaps the view.
                stack.files = root.files(30);
                root.eq(stack.view, "fan", "the view stays put while open");
                root.eq(stack.buttonLabel, "19 More in Files", "a refresh updates the overflow count");
                stack.viewAs = "grid";
                root.stackItem = null;
                break;
            case 11:
                root.stackItem = {
                    key: "folder:/d"
                };
                root.eq(stack.view, "grid", "Grid chosen opens as a Grid even when it would fit");
                stack.sideDock = true;
                stack.viewAs = "fan";
                root.stackItem = null;
                break;
            case 12:
                stack.files = root.files(2);
                root.stackItem = {
                    key: "folder:/d"
                };
                root.eq(stack.view, "grid", "a side Dock opens a Grid even when Fan is chosen");
                root.stackItem = null;
                break;
            default:
                running = false;
                for (var i = 0; i < root.failures.length; i++)
                    console.log("FAIL " + root.failures[i]);
                console.log("dock-folder-stack: " + root.checks + " checks");
                console.log("dock-folder-stack: done");
                Qt.quit();
            }
        }
    }
    Timer {
        id: reopenSoon
        interval: 50
        onTriggered: root.stackItem = {
            key: "folder:/d"
        }
    }
}
