pragma Singleton
// Recording desktop-tools dependency: hits, flags, search updates and opens.
import QtQml

QtObject {
    property var fileHits: []
    property var recentHits: []
    property string fileQuery: ""
    property bool fileSearchPending: false
    property bool recentLoading: false
    property var searches: []
    property var opens: []

    function updateFileSearch(query) {
        var next = searches.slice();
        next.push(String(query));
        searches = next;
    }

    function relTime(epochSeconds) {
        return "rel" + String(epochSeconds);
    }

    function openPath(path) {
        var next = opens.slice();
        next.push(String(path));
        opens = next;
    }
}
