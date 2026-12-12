// Offscreen behaviour smoke for services/BluetoothService.qml.
//
// Run by tests/backend-bluetooth.test.sh with the fake Quickshell.Bluetooth
// module from tests/qml-stubs-backend-bluetooth. No BlueZ, D-Bus, Wayland,
// shell process or live adapter is involved. The service is copied into a
// temporary import tree and instantiated exactly as imported code.
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import "../services"

Item {
    id: host
    visible: false

    property var svc: null
    property var steps: []
    property int stepIndex: -1
    property string tieOrder: ""

    BluetoothAdapter { id: fakeAdapter }
    BluetoothDevice {
        id: dAirpods
        address: "AA:00:00:00:00:01"
        name: "AirPods Pro"
        connected: true
        paired: true
        batteryAvailable: true
        battery: 0.86
    }
    BluetoothDevice {
        id: dKeychron
        address: "BB:00:00:00:00:02"
        name: "Keychron K2"
        connected: true
        paired: false
        batteryAvailable: true
        battery: 0.004
    }
    BluetoothDevice {
        id: dDesk
        address: "CC:00:00:00:00:03"
        name: "Desk Speaker"
        connected: false
        paired: false
        bonded: true
        batteryAvailable: false
        battery: 0.5
    }
    BluetoothDevice {
        id: dSony
        address: "DD:00:00:00:00:04"
        name: ""
        deviceName: "Sony WH-1000XM5"
        connected: false
        paired: true
    }
    BluetoothDevice {
        id: dMouse
        address: "EE:00:00:00:00:05"
        name: "Magic Mouse"
        connected: false
        paired: false
    }
    BluetoothDevice {
        id: dMystery
        address: "FF:00:00:00:00:06"
        name: "Mystery Box"
        connected: false
        paired: false
    }
    BluetoothDevice {
        id: dPixel
        address: "11:00:00:00:00:07"
        name: "Pixel 8"
        connected: false
        paired: false
    }
    BluetoothDevice {
        id: dXbox
        address: "22:00:00:00:00:08"
        name: "Xbox Controller"
        connected: false
        paired: false
    }
    BluetoothDevice {
        id: dNoName
        address: "ZZ:00:00:00:00:09"
        name: ""
        deviceName: ""
        connected: false
        paired: false
    }
    BluetoothDevice {
        id: dNoAddress
        address: ""
        name: "Ghost Device"
        connected: true
        paired: true
    }
    BluetoothDevice {
        id: dExtra
        address: "44:00:00:00:00:0A"
        name: "Studio Display"
        connected: false
        paired: false
    }
    BluetoothDevice {
        id: dTieA
        address: "55:00:00:00:00:0B"
        name: "Tie Device"
        connected: false
        paired: false
    }
    BluetoothDevice {
        id: dTieB
        address: "66:00:00:00:00:0C"
        name: "Tie Device"
        connected: false
        paired: false
    }

    Timer {
        id: pump
        interval: 1
        repeat: false
        onTriggered: host.advance()
    }

    function check(condition, message) {
        if (!condition) throw new Error(message);
    }

    function eq(actual, expected, message) {
        if (actual !== expected)
            throw new Error(message + " (got " + JSON.stringify(actual) +
                            ", expected " + JSON.stringify(expected) + ")");
    }

    function names() {
        return svc.devices.map(function (d) { return d.name; });
    }

    function entry(mac) {
        var list = svc.devices;
        for (var i = 0; i < list.length; i++)
            if (list[i].mac === mac) return list[i];
        return null;
    }

    function callCount(device, name) {
        var n = 0;
        for (var i = 0; i < device.calls.length; i++)
            if (device.calls[i] === name) n++;
        return n;
    }

    function resetCalls() {
        var all = [dAirpods, dKeychron, dDesk, dSony, dMouse, dMystery,
                   dPixel, dXbox, dNoName, dNoAddress, dExtra];
        for (var i = 0; i < all.length; i++) all[i].clearCalls();
    }

    function step(label, fn) {
        steps.push({ label: label, fn: fn });
    }

    function pause(ms) {
        steps.push({ label: "wait " + ms, wait: ms });
    }

    function advance() {
        stepIndex++;
        if (stepIndex >= steps.length) {
            console.log("backend-bluetooth: ok");
            Qt.exit(0);
            return;
        }
        var current = steps[stepIndex];
        if (Object.prototype.hasOwnProperty.call(current, "wait")) {
            pump.interval = current.wait;
            pump.restart();
            return;
        }
        try {
            current.fn();
        } catch (e) {
            console.error("backend-bluetooth: FAIL [" + current.label + "]: " +
                          (e && e.message ? e.message : e));
            Qt.exit(1);
            return;
        }
        pump.interval = 1;
        pump.restart();
    }

    function build() {
        step("no adapter no-ops", function () {
            check(svc.adapter === null || svc.adapter === undefined,
                  "adapter must be absent");
            check(svc.present === false, "present must be false without an adapter");
            check(svc.on === false, "on must be false without an adapter");
            check(svc.scanning === false, "scanning must be false without an adapter");
            svc.error = "no adapter";
            svc.scan();
            svc.stopScan();
            svc.toggle();
            svc.setPowered(true);
            svc.refresh();
            check(svc.on === false, "power no-op changed on");
            check(svc.scanning === false, "scan no-op changed scanning");
            eq(svc.error, "no adapter", "no-adapter no-ops must not clear error");
            eq(svc.devices.length, 0, "empty model must project no devices");
            eq(svc.connected, 0, "empty model must report no connected devices");
            eq(svc.connectedName, "", "empty model must have no connected name");
            svc.error = "";
        });

        step("adapter off and discovery", function () {
            Bluetooth.defaultAdapter = fakeAdapter;
            fakeAdapter.enabled = false;
            fakeAdapter.discovering = false;
            check(svc.present === true, "present must follow the adapter");
            check(svc.on === false, "off adapter must read as off");
            check(svc.scanning === false, "off adapter must not scan");
            svc.error = "e0";
            svc.scan();
            check(fakeAdapter.discovering === false, "scan must no-op while off");
            eq(svc.error, "e0", "scan must not clear error");
            svc.setPowered(true);
            eq(fakeAdapter.enabled, true, "setPowered(true) must enable");
            eq(svc.on, true, "on must follow strict true");
            check(fakeAdapter.discovering === false,
                  "powering on must not start discovery");
            eq(svc.error, "e0", "setPowered must not clear error");
            svc.error = "e1";
            svc.scan();
            eq(fakeAdapter.discovering, true, "scan must start discovery when on");
            eq(svc.scanning, true, "scanning must follow discovery");
            eq(svc.error, "e1", "scan must not clear error");
            svc.stopScan();
            eq(fakeAdapter.discovering, false, "stopScan must stop discovery");
            eq(svc.error, "e1", "stopScan must not clear error");
            svc.error = "e2";
            svc.refresh();
            eq(svc.error, "e2", "refresh must not clear error");
        });

        step("strict booleans and toggle", function () {
            fakeAdapter.enabled = 1;
            check(svc.on === false, "on must require enabled === true");
            fakeAdapter.enabled = false;
            fakeAdapter.discovering = 1;
            check(svc.scanning === false,
                  "scanning must require discovering === true");
            fakeAdapter.discovering = false;

            fakeAdapter.enabled = false;
            fakeAdapter.discovering = true;
            svc.stopScan();
            eq(fakeAdapter.discovering, false, "stopScan must work while off");

            fakeAdapter.enabled = true;
            fakeAdapter.discovering = false;
            svc.error = "keep";
            svc.setPowered(1);
            eq(fakeAdapter.enabled, false,
               "setPowered must assign only strict true");
            eq(svc.error, "keep", "setPowered must not clear error");
            svc.setPowered(true);
            eq(fakeAdapter.enabled, true, "setPowered(true) must restore power");
            check(fakeAdapter.discovering === false,
                  "setPowered(true) must not scan");

            fakeAdapter.enabled = true;
            fakeAdapter.discovering = true;
            svc.error = "stale";
            svc.toggle();
            eq(fakeAdapter.enabled, false, "toggle must flip power off");
            eq(fakeAdapter.discovering, false,
               "toggle off must stop discovery first");
            eq(svc.error, "", "toggle must clear error");
            check(svc.on === false && svc.scanning === false,
                  "on and scanning must follow toggle off");
            svc.toggle();
            eq(fakeAdapter.enabled, true, "toggle must flip power on");
            check(fakeAdapter.discovering === false,
                  "toggle on must not start discovery");

            fakeAdapter.enabled = true;
            fakeAdapter.discovering = true;
            svc.setPowered(false);
            eq(fakeAdapter.enabled, false, "setPowered(false) must disable");
            eq(fakeAdapter.discovering, false,
               "setPowered(false) must stop discovery");
            fakeAdapter.enabled = true;
            fakeAdapter.discovering = false;
        });

        step("populate model", function () {
            Bluetooth.devices.setDevices([dNoName, dPixel, dMouse, dAirpods,
                                          dDesk, dXbox, dKeychron, dSony,
                                          dMystery, dNoAddress]);
        });
        pause(40);

        step("projection, order, icons and aggregates", function () {
            var expected = ["AirPods Pro", "Keychron K2", "Desk Speaker",
                            "Sony WH-1000XM5", "Magic Mouse", "Mystery Box",
                            "Pixel 8", "Xbox Controller", "ZZ:00:00:00:00:09"];
            eq(names().join(" | "), expected.join(" | "),
               "connected, then paired, then locale name order");
            eq(svc.devices.length, 9, "empty-address devices must be omitted");
            eq(svc.connected, 2, "connected count");
            eq(svc.connectedName, "2 Connected",
               "two or more connected devices use the count form");
            eq(entry("AA:00:00:00:00:01").bat, "86", "battery rounding");
            eq(entry("BB:00:00:00:00:02").bat, "0", "battery floor rounding");
            eq(entry("CC:00:00:00:00:03").bat, "",
               "unavailable battery must be empty");
            eq(entry("CC:00:00:00:00:03").paired, true,
               "bonded must count as paired");
            eq(entry("EE:00:00:00:00:05").paired, false,
               "unpaired stays unpaired");
            eq(entry("AA:00:00:00:00:01").connected, true, "connected field");
            eq(entry("DD:00:00:00:00:04").name, "Sony WH-1000XM5",
               "deviceName fallback");
            eq(entry("ZZ:00:00:00:00:09").name, "ZZ:00:00:00:00:09",
               "address fallback");
            eq(entry("AA:00:00:00:00:01").icon, "headphones", "headphones icon");
            eq(entry("BB:00:00:00:00:02").icon, "keyboard", "keyboard icon");
            eq(entry("CC:00:00:00:00:03").icon, "speaker", "speaker icon");
            eq(entry("DD:00:00:00:00:04").icon, "headphones", "WH- icon");
            eq(entry("EE:00:00:00:00:05").icon, "mouse", "mouse icon");
            eq(entry("FF:00:00:00:00:06").icon, "bluetooth", "default icon");
            eq(entry("11:00:00:00:00:07").icon, "phone", "phone icon");
            eq(entry("22:00:00:00:00:08").icon, "gamepad", "gamepad icon");
            eq(entry("ZZ:00:00:00:00:09").icon, "bluetooth",
               "address fallback uses the default icon");
            eq(svc.iconFor(""), "bluetooth", "empty icon name");
            eq(svc.iconFor("SOME HEADPHONES"), "headphones",
               "icon matching must be case-insensitive");
            eq(svc.iconFor("Magic Mouse"), "mouse", "magic mouse icon");
            eq(svc.iconFor("Keychron"), "keyboard", "keychron icon");
            eq(svc.iconFor("Soundbar"), "speaker", "soundbar icon");
            eq(svc.iconFor("DualSense"), "gamepad", "dualsense icon");
            eq(svc.iconFor("iPhone"), "phone", "iphone icon");
            eq(svc.iconFor("Xbox Headset"), "headphones",
               "first matching icon category wins");
            eq(svc.iconFor("Trackpad"), "mouse", "trackpad icon");
        });

        step("strict projected fields", function () {
            dMouse.connected = 1;
            dMouse.paired = "true";
            dMouse.bonded = 1;
        });
        pause(10);
        step("check strict projected fields", function () {
            eq(entry("EE:00:00:00:00:05").connected, false,
               "connected must be strict true");
            eq(entry("EE:00:00:00:00:05").paired, false,
               "paired and bonded must be strict true");
            dMouse.connected = false;
            dMouse.paired = false;
            dMouse.bonded = false;
        });
        pause(10);

        step("live battery, name and availability updates", function () {
            dAirpods.battery = 0.14;
            dPixel.name = "Pixel 9";
            dDesk.batteryAvailable = true;
            dDesk.battery = 0.999;
            dSony.deviceName = "Sony Speaker";
            dSony.trusted = true;
        });
        pause(20);
        step("check live updates", function () {
            eq(entry("AA:00:00:00:00:01").bat, "14",
               "battery change must re-project");
            eq(entry("11:00:00:00:00:07").name, "Pixel 9",
               "name change must re-project");
            check(names().indexOf("Pixel 9") >= 0, "renamed device must be listed");
            eq(entry("CC:00:00:00:00:03").bat, "100",
               "battery availability and rounding must re-project");
            eq(entry("DD:00:00:00:00:04").name, "Sony Speaker",
               "deviceName change must re-project");
            eq(entry("DD:00:00:00:00:04").icon, "speaker",
               "deviceName change must reclassify the icon");
            eq(entry("DD:00:00:00:00:04").trusted, undefined,
               "trusted must not become a projected device field");
            eq(svc.busy, "", "trusted change must not set busy");
            eq(svc.error, "", "trusted change must not set an error");
            dDesk.batteryAvailable = false;
        });
        pause(10);

        step("add device", function () {
            Bluetooth.devices.addDevice(dExtra);
        });
        pause(20);
        step("check add", function () {
            check(entry("44:00:00:00:00:0A") !== null,
                  "added device must appear");
            check(names().indexOf("Studio Display") >= 0,
                  "added device name must appear");
        });

        step("remove device", function () {
            Bluetooth.devices.removeDevice(dExtra);
        });
        pause(20);
        step("check remove", function () {
            eq(entry("44:00:00:00:00:0A"), null,
               "removed device must leave the projection");
            check(names().indexOf("Studio Display") < 0,
                  "removed device name must leave the list");
        });

        step("equal names", function () {
            Bluetooth.devices.addDevice(dTieA);
            Bluetooth.devices.addDevice(dTieB);
        });
        pause(20);
        step("check equal names", function () {
            var ties = [];
            var list = svc.devices;
            var first = -1;
            var second = -1;
            for (var i = 0; i < list.length; i++) {
                if (list[i].name !== "Tie Device") continue;
                ties.push(list[i].mac);
                if (first < 0) first = i;
                else second = i;
            }
            eq(ties.length, 2, "both equal-name devices must appear");
            check(ties.indexOf("55:00:00:00:00:0B") >= 0,
                  "first equal-name device must appear");
            check(ties.indexOf("66:00:00:00:00:0C") >= 0,
                  "second equal-name device must appear");
            eq(second - first, 1, "equal-name devices must be adjacent");
            var pixelIndex = -1;
            var xboxIndex = -1;
            for (var j = 0; j < list.length; j++) {
                if (list[j].name === "Pixel 9") pixelIndex = j;
                if (list[j].name === "Xbox Controller") xboxIndex = j;
            }
            check(pixelIndex >= 0 && xboxIndex >= 0,
                  "tie-neighbour devices must be present");
            check(first > pixelIndex && second < xboxIndex,
                  "equal names must sit at the documented name position");
            // Qt's V4 Array.sort is not stable, so source order cannot be
            // asserted against HEAD. Pin the documented key's observable
            // guarantees instead: both entries are present, adjacent, at the
            // name position, and repeatable for the same model.
            host.tieOrder = ties.join("|");
            svc.refresh();
        });
        pause(10);
        step("check equal names after refresh", function () {
            var ties = [];
            var list = svc.devices;
            for (var i = 0; i < list.length; i++)
                if (list[i].name === "Tie Device") ties.push(list[i].mac);
            eq(ties.join("|"), host.tieOrder,
               "equal-name order must be deterministic across refresh");
            Bluetooth.devices.setDevices(Bluetooth.devices.values.slice());
        });
        pause(20);
        step("check equal names after model reset", function () {
            var ties = [];
            var list = svc.devices;
            for (var i = 0; i < list.length; i++)
                if (list[i].name === "Tie Device") ties.push(list[i].mac);
            eq(ties.join("|"), host.tieOrder,
               "equal-name order must be deterministic across a model reset");
            Bluetooth.devices.removeDevice(dTieA);
            Bluetooth.devices.removeDevice(dTieB);
        });
        pause(20);
        step("check equal names removed", function () {
            check(names().indexOf("Tie Device") < 0,
                  "tie devices must leave the list after removal");
        });

        step("reorder model", function () {
            Bluetooth.devices.setDevices([dNoName, dMystery, dXbox, dPixel,
                                          dMouse, dSony, dDesk, dKeychron,
                                          dAirpods, dNoAddress]);
        });
        pause(40);
        step("check reorder", function () {
            var expected = ["AirPods Pro", "Keychron K2", "Desk Speaker",
                            "Sony Speaker", "Magic Mouse", "Mystery Box",
                            "Pixel 9", "Xbox Controller", "ZZ:00:00:00:00:09"];
            eq(names().join(" | "), expected.join(" | "),
               "source order must not change the sorted projection");
        });

        step("one connected", function () {
            dKeychron.connected = false;
        });
        pause(10);
        step("check one connected", function () {
            eq(svc.connected, 1, "connected count after one disconnect");
            eq(svc.connectedName, "AirPods Pro",
               "a single connected device is named");
        });

        step("no connected", function () {
            dAirpods.connected = false;
        });
        pause(10);
        step("check no connected", function () {
            eq(svc.connected, 0, "connected count after all disconnect");
            eq(svc.connectedName, "", "no connected devices has an empty name");
        });

        step("restore connected devices", function () {
            dAirpods.connected = true;
            dKeychron.connected = true;
        });
        pause(10);
        step("check restored connected", function () {
            eq(svc.connected, 2, "restored connected count");
            eq(svc.connectedName, "2 Connected", "restored count name");
        });

        step("three connected", function () {
            dMouse.connected = true;
        });
        pause(10);
        step("check three connected", function () {
            eq(svc.connected, 3, "three connected count");
            eq(svc.connectedName, "3 Connected", "three connected count name");
            dMouse.connected = false;
        });
        pause(10);

        step("disconnect starts and busy gate", function () {
            resetCalls();
            svc.error = "stale";
            svc.connectDevice("BB:00:00:00:00:02", true);
            eq(svc.busy, "BB:00:00:00:00:02", "disconnect must set busy");
            eq(svc.busyAction, "disconnect", "disconnect action name");
            eq(svc.error, "", "disconnect must clear the error");
            eq(callCount(dKeychron, "disconnect"), 1,
               "disconnect must call disconnect once");
            svc.connectDevice("BB:00:00:00:00:02", true);
            svc.connectDevice("AA:00:00:00:00:01", true);
            eq(callCount(dKeychron, "disconnect"), 1,
               "busy gate must ignore a duplicate disconnect");
            eq(callCount(dAirpods, "disconnect"), 0,
               "busy gate must ignore another device");
            eq(svc.busy, "BB:00:00:00:00:02",
               "busy gate must keep the original device");
        });
        step("disconnect completes", function () {
            dKeychron.connected = false;
        });
        pause(10);
        step("check disconnect", function () {
            eq(svc.busy, "", "connected change must clear disconnect busy");
            eq(svc.busyAction, "", "connected change must clear disconnect action");
        });

        step("paired connect starts and busy gate", function () {
            resetCalls();
            dDesk.connected = false;
            dDesk.trusted = false;
            svc.error = "stale";
            svc.connectDevice("CC:00:00:00:00:03", false);
            eq(svc.busy, "CC:00:00:00:00:03", "paired connect must set busy");
            eq(svc.busyAction, "connect", "paired connect action name");
            eq(svc.error, "", "paired connect must clear the error");
            eq(dDesk.trusted, true, "paired connect must trust the device");
            eq(callCount(dDesk, "connect"), 1,
               "paired connect must call connect once");
            eq(callCount(dDesk, "pair"), 0,
               "paired connect must not pair again");
            svc.connectDevice("CC:00:00:00:00:03", false);
            eq(callCount(dDesk, "connect"), 1,
               "busy gate must not duplicate connect");
        });
        step("trusted change during connect", function () {
            dDesk.trusted = false;
        });
        pause(10);
        step("check trusted change during connect", function () {
            eq(svc.busy, "CC:00:00:00:00:03",
               "a trusted-only change must not clear busy");
            eq(svc.busyAction, "connect",
               "a trusted-only change must not clear the action");
            eq(callCount(dDesk, "connect"), 1,
               "a trusted-only change must not repeat connect");
            eq(svc.error, "", "a trusted-only change must not set an error");
        });
        step("paired connect completes", function () {
            dDesk.connected = true;
        });
        pause(10);
        step("check paired connect", function () {
            eq(svc.busy, "", "paired connect must clear on connection");
            eq(svc.busyAction, "", "paired connect must clear its action");
            dDesk.connected = false;
        });
        pause(10);

        step("pair success starts", function () {
            resetCalls();
            dPixel.paired = false;
            dPixel.bonded = false;
            dPixel.pairing = false;
            dPixel.connected = false;
            dPixel.trusted = false;
            svc.error = "stale";
            svc.connectDevice("11:00:00:00:00:07", false);
            eq(svc.busy, "11:00:00:00:00:07", "pair must set busy");
            eq(svc.busyAction, "connect", "pair action name");
            eq(svc.error, "", "pair must clear the error");
            eq(dPixel.trusted, false, "pair must not trust before success");
            eq(callCount(dPixel, "pair"), 1, "pair must call pair once");
            eq(callCount(dPixel, "connect"), 0,
               "pair must not connect before success");
        });
        step("pair success events: paired before pairing end", function () {
            dPixel.pairing = true;
            dPixel.paired = true;
            dPixel.pairing = false;
        });
        pause(10);
        step("check pair success", function () {
            eq(callCount(dPixel, "connect"), 1,
               "paired event must request exactly one connect");
            eq(dPixel.trusted, true, "pair success must trust the device");
            eq(svc.busy, "11:00:00:00:00:07",
               "pair success must stay busy until connected");
            svc.connectDevice("11:00:00:00:00:07", false);
            eq(callCount(dPixel, "connect"), 1,
               "busy gate must not duplicate the post-pair connect");
        });
        step("pair success completes", function () {
            dPixel.connected = true;
        });
        pause(10);
        step("check pair success connection", function () {
            eq(svc.busy, "", "pair connect must clear on connection");
            eq(svc.busyAction, "", "pair connect must clear its action");
            dPixel.connected = false;
        });
        pause(10);

        step("pair failure starts", function () {
            resetCalls();
            dMystery.paired = false;
            dMystery.bonded = false;
            dMystery.pairing = false;
            dMystery.connected = false;
            dMystery.trusted = false;
            svc.error = "stale";
            svc.connectDevice("FF:00:00:00:00:06", false);
            eq(svc.busy, "FF:00:00:00:00:06", "pair failure must set busy");
            eq(callCount(dMystery, "pair"), 1, "pair failure must call pair");
        });
        step("pair failure events: pairing end before paired", function () {
            dMystery.pairing = true;
            dMystery.pairing = false;
        });
        pause(10);
        step("check pair failure", function () {
            eq(svc.error, "Could not pair the device.", "pair failure text");
            eq(svc.busy, "", "pair failure must clear busy");
            eq(svc.busyAction, "", "pair failure must clear the action");
            eq(dMystery.trusted, false, "pair failure must not trust");
            eq(callCount(dMystery, "connect"), 0,
               "pair failure must not connect");
            dMystery.paired = true;
        });
        pause(10);
        step("check late paired event", function () {
            eq(callCount(dMystery, "connect"), 0,
               "a late paired event must not connect outside busy");
            eq(svc.error, "Could not pair the device.",
               "a late paired event must not clear the error");
            eq(svc.busy, "", "a late paired event must not set busy");
        });

        step("forget starts and busy gate", function () {
            resetCalls();
            dSony.trusted = true;
            dSony.paired = false;
            svc.error = "stale";
            svc.forget("DD:00:00:00:00:04");
            eq(svc.busy, "DD:00:00:00:00:04", "forget must set busy");
            eq(svc.busyAction, "forget", "forget action name");
            eq(svc.error, "", "forget must clear the error");
            eq(dSony.trusted, false, "forget must untrust the device");
            eq(callCount(dSony, "forget"), 1, "forget must call forget once");
            svc.forget("DD:00:00:00:00:04");
            eq(callCount(dSony, "forget"), 1,
               "busy gate must not duplicate forget");
        });
        step("paired transition during forget", function () {
            dSony.paired = true;
            eq(dSony.trusted, true,
               "a paired transition during forget must trust the device");
            eq(callCount(dSony, "connect"), 1,
               "a paired transition during forget must request connect");
            eq(svc.busy, "DD:00:00:00:00:04",
               "a paired transition during forget must keep the session");
            eq(svc.busyAction, "forget",
               "a paired transition during forget must keep the forget action");
            eq(svc.error, "", "a paired transition during forget must not error");
        });
        pause(4200);
        step("check forget in flight", function () {
            eq(svc.busy, "DD:00:00:00:00:04",
               "forget must still be busy before the reset");
            eq(svc.busyAction, "forget",
               "forget action must still be set before the reset");
            eq(svc.error, "", "forget must not set an early error");
        });
        pause(2200);
        step("check forget reset", function () {
            eq(svc.busy, "", "5 s forget reset must clear busy");
            eq(svc.busyAction, "", "5 s forget reset must clear the action");
            eq(svc.error, "", "5 s forget reset must not set an error");
        });

        step("timeout starts", function () {
            resetCalls();
            dNoName.paired = true;
            dNoName.bonded = false;
            dNoName.pairing = false;
            dNoName.connected = false;
            dNoName.trusted = false;
            svc.error = "stale";
            svc.connectDevice("ZZ:00:00:00:00:09", false);
            eq(svc.busy, "ZZ:00:00:00:00:09", "timeout test must set busy");
            eq(svc.busyAction, "connect", "timeout test action name");
            eq(callCount(dNoName, "connect"), 1,
               "timeout test must request the connect");
        });
        pause(30000);
        step("check timeout in flight", function () {
            eq(svc.busy, "ZZ:00:00:00:00:09",
               "the action must still be busy before the watchdog");
            eq(svc.busyAction, "connect",
               "the action must still be set before the watchdog");
            eq(svc.error, "", "the watchdog must not fire early");
        });
        pause(8000);
        step("check timeout", function () {
            eq(svc.error, "The Bluetooth operation timed out.",
               "action timeout text");
            eq(svc.busy, "", "timeout must clear busy");
            eq(svc.busyAction, "", "timeout must clear the action");
        });

        step("device removal updates projection", function () {
            Bluetooth.devices.removeDevice(dNoName);
        });
        pause(20);
        step("check device removal", function () {
            eq(entry("ZZ:00:00:00:00:09"), null,
               "removed device must leave the projection");
            check(names().indexOf("ZZ:00:00:00:00:09") < 0,
                  "removed device name must leave the list");
            eq(svc.connected, 1, "removal must not change unrelated aggregates");
            eq(svc.connectedName, "AirPods Pro",
               "removal must keep the remaining connected name");
        });

        step("action device removal starts", function () {
            resetCalls();
            dSony.connected = false;
            dSony.paired = true;
            svc.connectDevice("DD:00:00:00:00:04", false);
            eq(svc.busy, "DD:00:00:00:00:04",
               "action device removal must start a session");
            eq(callCount(dSony, "connect"), 1,
               "action device removal must request connect");
            Bluetooth.devices.removeDevice(dSony);
        });
        pause(20);
        step("check action device removal", function () {
            eq(entry("DD:00:00:00:00:04"), null,
               "removed action device must leave the list");
            eq(svc.busy, "DD:00:00:00:00:04",
               "removing a busy device must not clear the session");
            dSony.connected = true;
        });
        pause(20);
        step("check removed action clears", function () {
            eq(svc.busy, "", "the removed action device must still clear busy");
            eq(svc.busyAction, "", "the removed action device must clear the action");
            dSony.connected = false;
        });
        pause(10);

        step("cross-device busy clear starts", function () {
            resetCalls();
            dDesk.connected = false;
            dDesk.paired = false;
            dDesk.bonded = true;
            dXbox.connected = false;
            svc.connectDevice("CC:00:00:00:00:03", false);
            eq(svc.busy, "CC:00:00:00:00:03",
               "cross-device test must start a session");
            eq(svc.busyAction, "connect", "cross-device test action name");
            eq(callCount(dDesk, "connect"), 1,
               "cross-device test must request connect");
            Bluetooth.devices.removeDevice(dDesk);
        });
        pause(20);
        step("check busy device removed", function () {
            eq(entry("CC:00:00:00:00:03"), null,
               "the removed busy device must leave the list");
            eq(svc.busy, "CC:00:00:00:00:03",
               "removing the busy device alone must not clear the session");
            dXbox.connected = true;
        });
        pause(20);
        step("check cross-device busy clear", function () {
            eq(svc.busy, "",
               "another device connecting must clear the busy session");
            eq(svc.busyAction, "",
               "another device connecting must clear the busy action");
            eq(callCount(dDesk, "connect"), 1,
               "the removed busy device must not be connected again");
            dXbox.connected = false;
            Bluetooth.devices.addDevice(dDesk);
        });
        pause(20);
        step("check busy device restored", function () {
            check(entry("CC:00:00:00:00:03") !== null,
                  "the busy device must be restorable after the cross-device clear");
        });

        step("adapter removal", function () {
            Bluetooth.defaultAdapter = null;
        });
        pause(20);
        step("check adapter removal", function () {
            check(svc.adapter === null || svc.adapter === undefined,
                  "removed adapter must read as absent");
            check(svc.present === false, "present must clear with the adapter");
            check(svc.on === false, "removed adapter must read as off");
            check(svc.scanning === false, "removed adapter must not scan");
            svc.error = "adapter gone";
            svc.scan();
            svc.stopScan();
            svc.toggle();
            svc.setPowered(true);
            eq(svc.error, "adapter gone",
               "no-adapter actions must not clear the error");
            eq(svc.devices.length, 7,
               "adapter removal must not drop the device model");
        });

        step("empty model", function () {
            Bluetooth.devices.setDevices([]);
        });
        pause(20);
        step("check empty model", function () {
            eq(svc.devices.length, 0, "empty model must project no devices");
            eq(svc.connected, 0, "empty model must report no connected devices");
            eq(svc.connectedName, "", "empty model must have no connected name");
        });
    }

    Component.onCompleted: {
        fakeAdapter.devices = Bluetooth.devices;
        Bluetooth.defaultAdapter = null;
        Bluetooth.devices.setDevices([]);
        svc = BluetoothService;
        build();
        advance();
    }
}
