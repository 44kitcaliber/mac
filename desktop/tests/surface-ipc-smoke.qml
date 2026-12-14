import QtQuick
import "../services"

Item {
    id: host
    visible: false
    property var adapter: null
    property var liveAdapter: null
    property var calls: []

    QtObject {
        id: barDouble
        property int notifUnread: 2
        // NotificationService.deleteNotification recomputes unread from the cards; a dismissed unread card leaves one unread.
        function notifDelete(value) { host.calls.push(["bar", "dismiss", value]); notifUnread = Math.max(0, notifUnread - 1); }
    }
    QtObject {
        id: dockDouble
        property bool windowCapture: true
        onWindowCaptureChanged: host.calls.push(["dock", "captures", windowCapture])
    }

    function handler(target) {
        for (var i = 0; i < adapter.children.length; i++)
            if (adapter.children[i].target === target) return adapter.children[i];
        throw new Error("missing IPC target: " + target);
    }
    function check(value, message) { if (!value) throw new Error(message); }

    Component.onCompleted: {
        var c = Qt.createComponent("../services/SurfaceIpc.qml");
        check(c.status === Component.Ready, c.errorString());
        adapter = c.createObject(host, { bar: barDouble, dock: dockDouble });
        check(adapter !== null, "SurfaceIpc failed to instantiate");
        handler("glass").captures(false);
        check(!dockDouble.windowCapture, "glass capture switch did not reach Dock");
        handler("notifications").dismiss(12);
        check(barDouble.notifUnread === 1, "notification dismiss did not update unread count");

        var live = Qt.createComponent("../services/LiveStateIpc.qml");
        check(live.status === Component.Ready, live.errorString());
        liveAdapter = live.createObject(host);
        check(liveAdapter !== null, "LiveStateIpc failed to instantiate");
        var liveHandler = liveAdapter.children[0];
        check(liveHandler.target === "live", "live IPC target is missing");
        var brightness = JSON.parse(liveHandler.brightness());
        check(brightness.known && brightness.mode === "bl" && brightness.value === 0.6,
              "brightness state did not reach Settings");
        liveHandler.brightnessSet(0.4);
        check(BrightnessService.brightness === 0.4, "brightness action did not reach BrightnessService");
        liveHandler.notificationsClear();
        check(JSON.stringify(calls) === JSON.stringify([["dock", "captures", false], ["bar", "dismiss", 12]]),
              "unexpected SurfaceIpc call routing: " + JSON.stringify(calls));
        check(JSON.stringify(BrightnessService.calls) === JSON.stringify([["brightness", 0.4]]),
              "unexpected BrightnessService calls: " + JSON.stringify(BrightnessService.calls));
        check(JSON.stringify(NotificationService.calls) === JSON.stringify([["clear"]]),
              "unexpected NotificationService calls: " + JSON.stringify(NotificationService.calls));
        console.log("surface-ipc: ok");
        Qt.quit();
    }
}
