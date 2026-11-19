import QtQuick
import "SettingsRegistry.js" as Registry
import UI

// Navigation history and single page Loader for the Settings window.
Item {
    id: router

    property var ctx: null
    property var stack: []
    property var forwardStack: []
    property bool active: true
    readonly property string homeId: {
        var h = Registry.home();
        return h && h.id !== undefined ? String(h.id) : "";
    }
    readonly property var current: stack && stack.length > 0 ? stack[stack.length - 1] : null
    readonly property string currentId: current && current.id !== undefined ? String(current.id) : ""
    readonly property var route: current ? Registry.find(current.id) : null
    readonly property var routeProps: current && current.props ? current.props : ({})
    readonly property bool canBack: stack.length > 1
    readonly property bool canForward: forwardStack.length > 0
    readonly property string pageSource: route ? Registry.sourceFor(route) : ""
    readonly property bool loading: pageLoader.status === Loader.Loading
    property string loadError: ""
    property string searchQuery: ""

    // Loader state for superseding stale async loads and reusing same-source pages.
    property int loadSerial: 0
    property string requestedSource: ""
    property bool _ready: false
    property string _loadingSource: ""

    function makeEntry(id, props) {
        return { id: String(id), props: props || ({}) };
    }

    function commitStack(next, forward) {
        stack = next;
        forwardStack = forward || [];
        closeSearch();
        return true;
    }

    function push(id, props) {
        var key = String(id);
        if (!Registry.find(key)) {
            console.warn("[settings-router] unknown route: " + key);
            return false;
        }
        var next = stack.slice();
        var entry = makeEntry(key, props);
        if (key === currentId)
            next[next.length - 1] = entry;
        else
            next.push(entry);
        return commitStack(next);
    }

    function pop() {
        return back();
    }

    function back() {
        if (stack.length <= 1)
            return false;
        var next = stack.slice();
        var forward = forwardStack.slice();
        forward.push(next.pop());
        return commitStack(next, forward);
    }

    function forward() {
        if (forwardStack.length === 0)
            return false;
        var forward = forwardStack.slice();
        var next = stack.slice();
        next.push(forward.pop());
        return commitStack(next, forward);
    }

    function reset(id, props) {
        var key = id === undefined || id === null || id === "" ? homeId : String(id);
        if (!Registry.find(key)) {
            console.warn("[settings-router] unknown reset route: " + key);
            return false;
        }
        return commitStack([makeEntry(key, props)]);
    }

    function closeSearch() {
        searchQuery = "";
    }

    function setSearchQuery(query) {
        searchQuery = query === null || query === undefined ? "" : String(query);
    }

    function retry() {
        if (loadError === "")
            return;
        loadError = "";
        requestedSource = "";
        sync();
    }

    function applyToPage(item) {
        if (!item)
            return;
        item.ctx = ctx;
        item.route = route;
        item.routeProps = routeProps;
    }

    function sync() {
        if (!_ready)
            return;

        var source = pageSource;
        if (!active || !ctx || source === "") {
            loadSerial++;
            requestedSource = "";
            _loadingSource = "";
            if (pageLoader.source !== "")
                pageLoader.setSource("");
            return;
        }
        // Same QML file: update properties on the live page instead of reloading.
        if (requestedSource === source) {
            loadError = "";
            applyToPage(pageLoader.item);
            return;
        }
        loadError = "";
        var serial = ++loadSerial;
        requestedSource = source;
        _loadingSource = source;
        if (pageLoader.source !== "")
            pageLoader.source = "";

        Qt.callLater(function() {
            if (!router || serial !== router.loadSerial || !router.active || !router.ctx || router.pageSource !== source)
                return;

            pageLoader.setSource(source, {
                ctx: router.ctx,
                route: router.route,
                routeProps: router.routeProps
            });
        });
    }

    onStackChanged: Qt.callLater(sync)
    onActiveChanged: Qt.callLater(sync)
    onCtxChanged: Qt.callLater(sync)
    onPageSourceChanged: Qt.callLater(sync)
    Component.onCompleted: {
        _ready = true;
        if ((!stack || stack.length === 0) && homeId !== "")
            reset(homeId);
        else
            Qt.callLater(sync);
    }

    Loader {
        id: pageLoader
        anchors.fill: parent
        asynchronous: true
        onLoaded: router.applyToPage(item)
        onStatusChanged: {
            if (status !== Loader.Error)
                return;
            if (router._loadingSource === "" || router._loadingSource !== router.pageSource)
                return;
            router.loadError = "Could not load " + router._loadingSource;
            router.requestedSource = "";
            console.warn("[settings-router] page failed: " + router._loadingSource);
        }
    }

    StatusRow {
        anchors.centerIn: parent
        visible: router.loadError !== ""
        width: Math.min(parent.width - 48, 420)
        busy: false
        variant: "danger"
        title: "Could not load page"
        subtitle: router.loadError

        Button {
            text: "Retry"
            onClicked: router.retry()
        }
    }

    StatusRow {
        anchors.centerIn: parent
        visible: router.loading
        width: Math.min(parent.width - 48, 420)
        busy: true
        title: "Loading…"
    }
}
