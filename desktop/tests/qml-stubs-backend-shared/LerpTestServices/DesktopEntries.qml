pragma Singleton
// Recording desktop-entry catalog with the fields the services consume.
import QtQml

QtObject {
    property var applications: ({ values: [] })
    property var byIdMap: ({})
    property var heuristicCalls: []

    function byId(id) {
        var key = String(id);
        return Object.prototype.hasOwnProperty.call(byIdMap, key) ? byIdMap[key] : null;
    }

    function heuristicLookup(id) {
        var next = heuristicCalls.slice();
        next.push(String(id));
        heuristicCalls = next;
        return byId(id);
    }
}
