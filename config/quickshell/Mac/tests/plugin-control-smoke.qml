import QtQuick

Item {
    id: host
    visible: false
    property var calls: []
    QtObject {
        id: commands
        function list() { return [{ id: "test.command" }]; }
        function run(plugin, command) { host.calls.push([plugin, command]); }
    }
    QtObject {
        id: services
        function list() { return ["test.service"]; }
    }
    QtObject {
        id: themes
        function reload() { host.calls.push(["reload"]); }
        function restore() { host.calls.push(["restore"]); }
    }
    function check(ok, message) { if (!ok) throw new Error(message); }
    Component.onCompleted: {
        var component = Qt.createComponent("../services/PluginControlIpc.qml");
        check(component.status === Component.Ready, component.errorString());
        var adapter = component.createObject(host, {
            commandHost: commands, serviceHost: services, themeHost: themes
        });
        check(adapter !== null, "plugin adapter did not instantiate");
        var ipc = adapter.children[0];
        check(ipc.target === "plugins", "plugin target missing");
        var descriptors = JSON.parse(ipc.settingsList());
        check(descriptors.length === 1 && descriptors[0].manifest.settings.schema[0].key === "enabled",
              "plugin settings descriptor did not reach the app");
        check(ipc.set("example.plugin", "enabled", "true"), "plugin setting was rejected");
        check(JSON.parse(ipc.commands())[0].id === "test.command", "commands host not wired");
        ipc.run("test", "command");
        check(calls[0][0] === "test" && calls[0][1] === "command", "run host not wired");
        check(JSON.parse(ipc.services())[0] === "test.service", "services host not wired");
        console.log("plugin-control: ok");
        Qt.quit();
    }
}
