import QtQuick
import SettingsCore
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "../app" as App

Item {
    id: host
    visible: false
    function check(value, message) { if (!value) throw new Error(message); }
    // Exercise the Pipewire/UPower stub surface the Sound and Battery pages use.
    PwObjectTracker { id: seededTracker }
    // AudioService/BarFacade bind the whole node model.
    PwObjectTracker { id: nodesTracker; objects: Pipewire.nodes.values }
    // SoundPage assigns the default source too, which is null in this stub.
    PwObjectTracker { id: sinkTracker; objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }
    Timer {
        id: afterFirst
        interval: 1
        onTriggered: {
            var facade = App.SettingsFacade;
            check(facade.writer.command[6] === "setJson", "latest slider value was not dispatched");
            check(facade.writer.command[9] === "true", "pending slider value was not coalesced");
            facade.writer.running = false;
            afterSecond.start();
        }
    }
    Timer {
        id: afterSecond
        interval: 1
        onTriggered: {
            var facade = App.SettingsFacade;
            check(facade.writer.command[6] === "patch", "queued patch was not dispatched");
            check(facade.writer.command[7] === "dock", "queued patch lost its section");
            check(facade.writeQueue.length === 0, "write queue did not drain");
            // Per-display slider traffic needs the same coalescing as global
            // sliders: a drag must not queue one shell process per pixel.
            facade.setForScreen("dock", "DP-1", "iconSize", 60);
            facade.setForScreen("dock", "DP-1", "iconSize", 64);
            facade.setForScreen("dock", "DP-2", "iconSize", 70);
            check(facade.writeQueue.length === 2, "per-display slider writes were not coalesced");
            check(facade.writeQueue[0][4] === "64" && facade.writeQueue[1][4] === "70",
                  "per-display coalescing kept the wrong (or the wrong screen's) value");
            console.log("settings-write: ok");
            Qt.quit();
        }
    }
    Component.onCompleted: {
        // The stub's public properties must match SettingsCore's Q_PROPERTY
        // surface (settings-core/src/SettingsStore.h:34-48). Fixture-only
        // `_` members and generated change signals/functions are skipped.
        var declared = {
            appearance: "object", glass: "object", bar: "object", dock: "object",
            widgets: "object", tokens: "object", plugins: "object", titlebars: "object",
            configHome: "string", path: "string", ready: "boolean",
            generation: "number", schemaVersion: "number", diagnostics: "object"
        };
        var seen = [];
        for (var name in SettingsStore) {
            if (name === "objectName" || name.charAt(0) === "_" || /Changed$/.test(name)
                || typeof SettingsStore[name] === "function") continue;
            seen.push(name);
            check(Object.prototype.hasOwnProperty.call(declared, name),
                  "SettingsStore stub has a property missing from SettingsStore.h: " + name);
        }
        for (var expected in declared) {
            check(seen.indexOf(expected) >= 0,
                  "SettingsStore stub is missing header property: " + expected);
            check(typeof SettingsStore[expected] === declared[expected],
                  "SettingsStore stub has the wrong type for " + expected);
        }
        check(Array.isArray(SettingsStore.diagnostics),
              "SettingsStore stub diagnostics is not a QVariantList");
        // One store-change notification, as a load would produce.
        var changes = 0;
        SettingsStore.changed.connect(function () { changes++; });
        var before = SettingsStore.generation;
        SettingsStore.notifyChangedForTest();
        check(SettingsStore.generation === before + 1, "stub generation did not change");
        check(changes === 1, "stub did not emit one changed()");
        check(Pipewire.ready, "Pipewire stub is not ready");
        check(Pipewire.defaultAudioSink && Pipewire.defaultAudioSink.name === "test-sink"
              && Pipewire.defaultAudioSink.description === "Test Sink"
              && Pipewire.defaultAudioSink.isSink && Pipewire.defaultAudioSink.audio
              && Pipewire.defaultAudioSink.audio.volume === 0.5,
              "Pipewire stub has no usable fake default sink");
        check(Pipewire.defaultAudioSource === null, "Pipewire stub should have no default source");
        check(Pipewire.nodes.values.length === 1
              && Pipewire.nodes.values[0] === Pipewire.defaultAudioSink,
              "Pipewire nodes do not contain the fake sink");
        check(Pipewire.links.values.length === 0 && Pipewire.linkGroups.values.length === 0,
              "Pipewire link models should stay empty");
        check(seededTracker.objects.length === 1 && seededTracker.objects[0] === Pipewire.defaultAudioSink,
              "PwObjectTracker did not seed the fake sink");
        check(nodesTracker.objects.length === 1 && nodesTracker.objects[0] === Pipewire.defaultAudioSink,
              "PwObjectTracker did not take Pipewire.nodes.values");
        check(sinkTracker.objects.length === 2 && sinkTracker.objects[0] === Pipewire.defaultAudioSink
              && sinkTracker.objects[1] === null,
              "PwObjectTracker did not take SoundPage's [sink, null source] assignment");
        Pipewire.preferredDefaultAudioSink = Pipewire.defaultAudioSink;
        check(Pipewire.preferredDefaultAudioSink === Pipewire.defaultAudioSink,
              "Pipewire preferred default sink is not writable");
        var dev = UPower.displayDevice;
        check(dev && dev.percentage === 0.55
              && dev.isPresent === true && dev.state === 1,
              "UPower stub has no present fake display device");
        // BatteryPage.qml:16 must see the charging branch; the raw int alone
        // does not prove UPowerDeviceState.Charging resolves to it.
        var charging = dev && (dev.state === UPowerDeviceState.Charging
            || dev.state === UPowerDeviceState.FullyCharged);
        check(charging === true, "fake display device does not exercise BatteryPage's charging branch");
        check(UPowerDeviceState.Charging === 1 && UPowerDeviceState.FullyCharged === 4,
              "UPowerDeviceState constants do not match the real ordered enum");
        check(Array.isArray(UPower.devices.values) && UPower.devices.values.length === 0,
              "UPower devices stub should expose an empty values list");
        check(UPower.onBattery === false, "UPower onBattery should match the charging fake");
        var facade = App.SettingsFacade;
        facade.set("bar", "showSeconds", true);
        check(facade.writer.running, "first write was not dispatched");
        check(facade.writer.command.join(" ") === "qs -c Lerp ipc call config setJson bar showSeconds true",
              "Settings write bypassed the shell IPC");
        facade.set("bar", "showSeconds", false);
        facade.set("bar", "showSeconds", true);
        facade.patch("dock", { iconSize: 64 });
        check(facade.writeQueue.length === 2, "pending slider writes were not coalesced");
        facade.writer.running = false;
        afterFirst.start();
    }
}
