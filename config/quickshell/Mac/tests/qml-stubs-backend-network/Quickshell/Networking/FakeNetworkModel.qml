// Writable collection shape used for Networking.devices and a device's
// networks; valuesChanged drives both the service bindings and the fake
// Instantiator.
import QtQuick

QtObject {
    id: model
    property var values: []

    function setValues(items) { values = items; }
    function add(item) { values = values.concat([item]); }
    function remove(item) {
        var next = [];
        for (var i = 0; i < values.length; i++) if (values[i] !== item) next.push(values[i]);
        values = next;
    }
}
