import QtQuick

// Drop-hover state for the Dock's Trash and folder tiles, which darken like a press while files are held
// over them (macOS behaviour). One owner for the whole Dock, keyed by cell: a tile is lit only while it is
// the latest drop target AND its own DropArea still reports containsDrag.
//
// Any other Dock drop target (an app, the Dock body, a non-file drag), the tile's exit or drop, the Dock's
// drag-end timer, or no drag event for staleMs clears it. A tile used to keep a private flag that only its
// own exited()/dropped() reset, so a missed exit left it dark until the next drop.
QtObject {
    id: hover

    // hyprlerp resends wl_data_device.motion every 100 ms while the Dock has drag focus, so a held drag
    // refreshes the hover well inside this. If the Dock stops hearing about the drag, the tile clears.
    property int staleMs: 450
    property string key: ""

    readonly property Timer watchdog: Timer {
        interval: hover.staleMs
        onTriggered: hover.key = ""
    }

    function isLit(cellKey, containsDrag) {
        return containsDrag === true && cellKey !== "" && hover.key === cellKey;
    }
    // Files entered or moved over a Trash/folder tile.
    function over(cellKey) {
        if (!cellKey) { clear(); return; }
        if (hover.key !== cellKey) hover.key = cellKey;
        watchdog.restart();
    }
    // That tile's exited()/dropped(). Clears only its own key: Qt can send the old tile's exit after the
    // new tile's enter.
    function left(cellKey) {
        if (hover.key === cellKey) clear();
    }
    // The drag is over another Dock target, carries no files, or has ended.
    function clear() {
        watchdog.stop();
        if (hover.key !== "") hover.key = "";
    }
}
