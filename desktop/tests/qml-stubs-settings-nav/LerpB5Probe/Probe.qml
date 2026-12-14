pragma Singleton
// Recording surface shared by the B5 router pages, context fakes and stubs.
// It is intentionally behaviour-only: no production file imports this module.
import QtQuick

QtObject {
    property var events: []
    property var calls: []
    property int instanceSeq: 0
    property int liveItems: 0

    function reset() {
        events = [];
        calls = [];
        instanceSeq = 0;
        liveItems = 0;
    }

    function nextId() {
        instanceSeq++;
        liveItems++;
        return instanceSeq;
    }

    function recordDestroyed(iid) {
        liveItems--;
        events.push({ kind: "destroyed", iid: iid, route: "", props: "", extra: "" });
    }

    function json(value) {
        try {
            return JSON.stringify(value === undefined ? null : value);
        } catch (e) {
            return "<unserializable>";
        }
    }

    function record(kind, iid, route, props, extra) {
        events.push({
            kind: String(kind),
            iid: iid,
            route: route && route.id !== undefined ? String(route.id) : "",
            props: json(props),
            extra: extra === undefined ? "" : String(extra)
        });
    }

    function call(name, args) {
        calls.push({ name: String(name), args: json(args) });
    }

    function countEvent(kind) {
        var n = 0;
        for (var i = 0; i < events.length; i++)
            if (events[i].kind === kind) n++;
        return n;
    }

    function countEventFor(kind, routeId) {
        var n = 0;
        for (var i = 0; i < events.length; i++)
            if (events[i].kind === kind && events[i].route === routeId) n++;
        return n;
    }

    function lastEvent(kind) {
        for (var i = events.length - 1; i >= 0; i--)
            if (events[i].kind === kind) return events[i];
        return null;
    }

    function hasEvent(kind, routeId) {
        for (var i = 0; i < events.length; i++)
            if (events[i].kind === kind && (routeId === undefined || events[i].route === routeId))
                return true;
        return false;
    }

    function countCall(name) {
        var n = 0;
        for (var i = 0; i < calls.length; i++)
            if (calls[i].name === name) n++;
        return n;
    }
}
