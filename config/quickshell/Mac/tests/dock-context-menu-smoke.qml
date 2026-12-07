// Offscreen smoke for DockContextMenu's cascading submenus, run by dock-context-menu.test.sh:
// the List view's folder submenus (filled later) and the Options > Sort by / View content as menus.
import QtQuick
import "dock"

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

    property string ran: ""
    property var pending: null
    property bool open: true
    property real cx: 400

    QtObject {
        id: host
        property real labelK: 1
        property bool darkMode: true
        property string fontFamily: "Sans"
        property color accent: "#0A84FF"
        function fontForWeight(w, f) {
            return f;
        }
    }

    readonly property var sortBy: {
        "kind": "item",
        "label": "Sort by",
        "children": [
            {
                "kind": "item",
                "label": "Name",
                "run": function () {
                    root.ran = "name";
                }
            }
        ]
    }
    readonly property var options: {
        "kind": "item",
        "label": "Options",
        "children": [root.sortBy]
    }
    readonly property var sub: {
        "kind": "item",
        "label": "Folder",
        "icon": "",
        "children": function (done) {
            root.pending = done;
        }
    }
    readonly property var model: [
        {
            "kind": "item",
            "label": "a.txt",
            "run": function () {
                root.ran = "a";
            }
        },
        root.sub,
        {
            "kind": "sep"
        },
        root.options]

    DockContextMenu {
        id: menu
        host: host
        open: root.open
        menuModel: root.model
        menuCx: root.cx
        menuIconTop: 900
        panelWidth: root.width
        fallbackY: 900
        onDismissed: root.open = false
    }

    // Stand-ins for rows: openSub only reads their position.
    Item {
        id: rowSub
        parent: menu
        y: 32
    }
    Item {
        id: rowOptions
        parent: menu
        y: 69
    }
    Item {
        id: rowSort
        y: 6
    }

    property int step: 0
    Timer {
        interval: 200
        repeat: true
        running: true
        onTriggered: {
            root.step++;
            switch (root.step) {
            case 1:
                root.eq(menu.levels.length, 0, "no cascade at first");
                menu.rowHovered(0, rowOptions, root.options);
                break;
            case 2:
                root.eq(menu.levels.length, 1, "hovering Options opens its submenu");
                root.eq(menu.levels[0].x, menu.width - 4, "the submenu hangs right of the menu");
                rowSort.parent = menu;
                rowSort.y = menu.levels[0].y + 6;
                menu.rowHovered(1, rowSort, root.sortBy);
                break;
            case 3:
                root.eq(menu.levels.length, 2, "Sort by cascades a second level");
                root.eq(menu.levels[1].x, menu.levels[0].x + menu.levels[0].w - 4, "the second level hangs right of the first");
                menu.activate(root.sortBy.children[0], 2, rowSort);
                root.eq(root.ran, "name", "a submenu item runs");
                root.eq(root.open, false, "and closes the menu");
                break;
            case 4:
                root.eq(menu.levels.length, 0, "closing drops the cascades");
                root.open = true;
                menu.rowHovered(0, rowSub, root.sub);
                break;
            case 5:
                root.eq(menu.levels.length, 1, "a folder row opens its submenu");
                root.eq(menu.levels[0].model[0].label, "Loading…", "a folder submenu waits for its listing");
                root.pending([
                    {
                        "kind": "item",
                        "label": "inner.txt",
                        "run": function () {
                            root.ran = "inner";
                        }
                    },
                    {
                        "kind": "sep"
                    },
                    {
                        "kind": "item",
                        "label": "Open in Files"
                    }
                ]);
                root.eq(menu.levels[0].model.length, 3, "the listing fills the submenu");
                root.eq(menu.levels[0].model[0].label, "inner.txt", "with the folder's files");
                // A row without children closes the cascade at its level.
                menu.rowHovered(0, rowOptions, root.model[0]);
                break;
            case 6:
                root.eq(menu.levels.length, 0, "hovering a plain row closes the submenu");
                menu.rowHovered(0, rowSub, root.sub);
                break;
            case 7:
                menu.rowHovered(0, rowOptions, root.options);
                break;
            case 8:
                root.eq(menu.levels[0].entry, root.options, "Options replaces the folder submenu");
                // Near the right edge the cascade opens to the left.
                root.open = false;
                root.cx = 1880;
                root.open = true;
                menu.rowHovered(0, rowOptions, root.options);
                break;
            case 9:
                root.eq(menu.levels[0].x < 0, true, "at the screen edge the submenu opens left");
                root.eq(menu.x + menu.levels[0].x >= 0, true, "and stays on screen");
                break;
            default:
                running = false;
                for (var i = 0; i < root.failures.length; i++)
                    console.log("FAIL " + root.failures[i]);
                console.log("dock-context-menu: " + root.checks + " checks");
                console.log("dock-context-menu: done");
                Qt.quit();
            }
        }
    }
}
