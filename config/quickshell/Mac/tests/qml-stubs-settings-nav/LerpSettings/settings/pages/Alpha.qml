import QtQuick
import LerpB5Probe 1.0

// Recording page used for every leaf route. Initial-property order is pinned by
// `initial`, which is evaluated while the component is created, before
// Component.onCompleted runs.
Item {
    property var ctx
    property var route
    property var routeProps
    property int iid: 0
    readonly property string initial: (ctx ? String(ctx.tag || "ctx") : "-")
        + "|" + (route && route.id !== undefined ? String(route.id) : "-")
        + "|" + (routeProps && routeProps.marker !== undefined ? String(routeProps.marker) : "-")

    Component.onCompleted: {
        iid = Probe.nextId();
        Probe.record("created", iid, route, routeProps, initial);
    }
    Component.onDestruction: Probe.recordDestroyed(iid)
    onRouteChanged: Probe.record("route", iid, route, routeProps, "route")
    onRoutePropsChanged: Probe.record("props", iid, route, routeProps, "props")
    onCtxChanged: Probe.record("ctx", iid, route, routeProps, "ctx:" + (ctx ? String(ctx.tag || "ctx") : "-"))
}
