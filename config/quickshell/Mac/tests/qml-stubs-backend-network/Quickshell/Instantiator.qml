// Instantiator shadow for the network smokes. Quickshell's network/device
// collections expose their QObjects as `.values`; this fake creates one
// delegate per value and rebuilds on valuesChanged, so the real service's
// per-network Connections wiring is exercised offscreen.
import QtQuick

QtObject {
    id: inst
    property var model: null
    property Component delegate: null
    property var objects: []

    function values() {
        if (!model) return [];
        if (Array.isArray(model)) return model;
        return model.values !== undefined ? model.values : [];
    }
    function rebuild() {
        for (var i = 0; i < objects.length; i++) {
            if (objects[i].target !== undefined) objects[i].target = null;
            objects[i].destroy();
        }
        objects = [];
        var vals = values();
        if (!delegate) return;
        for (var j = 0; j < vals.length; j++) {
            if (!vals[j]) continue;
            var object = delegate.createObject(inst, { modelData: vals[j] });
            if (object) objects.push(object);
        }
    }

    property Connections modelWatcher: Connections {
        target: inst.model
        ignoreUnknownSignals: true
        function onValuesChanged() { inst.rebuild(); }
    }
    onModelChanged: rebuild()
    onDelegateChanged: rebuild()
    Component.onCompleted: rebuild()
}
