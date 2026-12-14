import QtQuick
import LerpB5Probe 1.0

Item {
    property var ctx
    property var route
    property var routeProps
    property int iid: 0
    readonly property string initial: (ctx ? String(ctx.tag || "ctx") : "-")
        + "|" + (route && route.id !== undefined ? String(route.id) : "-")
        + "|" + (routeProps && routeProps.marker !== undefined ? String(routeProps.marker) : "-")
    property int childrenSeen: 0

    Component.onCompleted: {
        iid = Probe.nextId();
        Probe.record("created", iid, route, routeProps, initial);
    }
    Component.onDestruction: Probe.recordDestroyed(iid)
    onRouteChanged: Probe.record("route", iid, route, routeProps, "route")
    onRoutePropsChanged: Probe.record("props", iid, route, routeProps, "props")
    onCtxChanged: Probe.record("ctx", iid, route, routeProps, "ctx:" + (ctx ? String(ctx.tag || "ctx") : "-"))

    Repeater {
        model: route && route.children ? route.children : []
        delegate: Item {
            Component.onCompleted: {
                parent.childrenSeen++;
                Probe.record("groupchild", 0, modelData, null, "");
            }
        }
    }
}
