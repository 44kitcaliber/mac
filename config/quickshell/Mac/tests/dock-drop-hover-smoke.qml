// Offscreen smoke: the Dock's Trash/folder drop-hover darkening (DockDropHover) enters cleanly and always
// clears on exit, drop, a move to another Dock target, drag end, and a lost exit. Run by dock-drop-hover.test.sh.
// `contains` stands in for each tile DropArea's containsDrag, which Qt sets on accepted enter and clears on
// leave/drop.
import QtQuick

Item {
    id: root
    property var failures: []
    property int checks: 0
    function ok(c, m) { checks++; if (!c) failures.push(m); }

    DockDropHover { id: h; staleMs: 120 }
    // Two Dock targets, as Qt sees them.
    property var contains: ({ "trash": false, "folder:Downloads": false })
    function lit(k) { return h.isLit(k, contains[k] === true); }
    function enter(k) { contains[k] = true; h.over(k); }        // Trash/folder onEntered with files
    function exit(k) { contains[k] = false; h.left(k); }        // onExited
    function drop(k) { h.left(k); contains[k] = false; }        // onDropped (Qt clears containsDrag after)

    function sync() {
        // Enter, hold, exit.
        enter("trash");
        ok(lit("trash"), "enter: Trash lit");
        h.over("trash");
        ok(lit("trash"), "move inside: Trash stays lit");
        exit("trash");
        ok(!lit("trash") && h.key === "", "exit: Trash cleared");

        // Drop on the Trash.
        enter("trash");
        drop("trash");
        ok(!lit("trash") && h.key === "", "drop: Trash cleared");

        // Trash -> folder, with Qt's old-exit-after-new-enter order.
        enter("trash");
        enter("folder:Downloads");
        ok(!lit("trash"), "move to folder: Trash no longer lit");
        ok(lit("folder:Downloads"), "move to folder: folder lit");
        exit("trash");
        ok(lit("folder:Downloads"), "late Trash exit does not clear the folder");
        exit("folder:Downloads");
        ok(h.key === "", "folder exit clears");

        // Trash -> app or Dock body (fileDragEnter), non-file drag (anyDragEnter), drag end (fileDragEnd).
        enter("trash"); h.clear();
        ok(!lit("trash"), "another Dock target clears the Trash even before its exit arrives");
        contains["trash"] = false;
        enter("trash"); h.clear(); contains["trash"] = false;
        ok(h.key === "" && !h.watchdog.running, "drag end clears and stops the watchdog");

        // Qt says the drag is not inside (left, disabled, cancelled): never lit, whatever the key.
        h.over("trash");
        ok(!h.isLit("trash", false), "not lit without containsDrag");
        h.clear();

        // Empty key never lights anything.
        h.over("");
        ok(h.key === "" && !h.isLit("", true), "empty key clears");
    }

    // Async: a lost exit (Qt stays containsDrag, no more events) clears after staleMs; a held drag
    // refreshed by the compositor's motion resend does not.
    property int phase: 0
    property int ticks: 0
    Timer {
        id: tick; interval: 30; repeat: true
        onTriggered: {
            if (root.phase === 0) {
                root.enter("trash");
                root.phase = 1; root.ticks = 0;
            } else if (root.phase === 1) {
                // Held: refresh every 30 ms (hyprlerp resends every 100 ms; staleMs here is 120).
                h.over("trash");
                root.ok(root.lit("trash"), "held drag stays lit (tick " + root.ticks + ")");
                if (++root.ticks >= 10) { root.phase = 2; root.ticks = 0; }
            } else if (root.phase === 2) {
                // Lost exit: contains stays true, no more over() calls.
                if (++root.ticks >= 8) {
                    root.ok(!root.lit("trash") && h.key === "", "lost exit: Trash clears after staleMs");
                    root.contains["trash"] = false;
                    root.phase = 3;
                }
            } else {
                stop();
                root.finish();
            }
        }
    }

    function finish() {
        if (failures.length) {
            for (var i = 0; i < failures.length; i++) console.log("FAIL dock-drop-hover: " + failures[i]);
        } else {
            console.log("dock-drop-hover: " + checks + " checks passed");
        }
        Qt.quit();
    }

    Component.onCompleted: { sync(); tick.start(); }
}
