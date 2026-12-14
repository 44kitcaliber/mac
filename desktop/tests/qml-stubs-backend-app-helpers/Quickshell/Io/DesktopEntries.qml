pragma Singleton
// In-memory DesktopEntries facade. byId is exact; heuristicLookup is a
// writable property (a function or null) so the AppHelpers fallback can be
// exercised with and without a heuristic. No desktop files are read.
import QtQuick

QtObject {
    property var entries: ({})
    property var byIdCalls: []
    property var heuristicCalls: []
    property var heuristicLookup: null

    function byId(id) {
        byIdCalls = byIdCalls.concat([id]);
        return Object.prototype.hasOwnProperty.call(entries, id) ? entries[id] : undefined;
    }

    function reset() {
        entries = ({});
        byIdCalls = [];
        heuristicCalls = [];
        heuristicLookup = null;
    }
}
