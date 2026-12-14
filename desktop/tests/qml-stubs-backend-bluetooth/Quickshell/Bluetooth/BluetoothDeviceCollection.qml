// Fake Quickshell ObjectModel. One `object` role makes modelData the live
// device object, matching the real UntypedObjectModel's `values` list.
import QtQuick

ListModel {
    id: model
    property var values: []

    function setDevices(list) {
        clear();
        var copy = [];
        var items = list || [];
        for (var i = 0; i < items.length; i++) {
            if (!items[i]) continue;
            append({ object: items[i] });
            copy.push(items[i]);
        }
        values = copy;
    }

    function addDevice(device) {
        if (!device) return;
        append({ object: device });
        values = values.concat([device]);
    }

    function removeDevice(device) {
        var copy = [];
        for (var i = 0; i < values.length; i++)
            if (values[i] !== device) copy.push(values[i]);
        setDevices(copy);
    }
}
