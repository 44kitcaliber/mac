import QtQuick
import UI

Item {
    id: row

    required property var option
    required property var store

    width: parent ? parent.width : 0
    height: Math.max(Theme.control.row, labelCol.height + 20, controlLoader.height + 16)

    function rawValue() {
        return store && option ? store.get(option.key) : undefined;
    }

    function boolValue() {
        return Boolean(rawValue());
    }

    function enumValues() {
        return option && Array.isArray(option.values) ? option.values : [];
    }

    function enumIndex() {
        var values = enumValues();
        var index = values.indexOf(rawValue());
        return index >= 0 ? index : 0;
    }

    function numberValue() {
        var value = Number(rawValue());
        if (isNaN(value))
            return option && option.min !== undefined ? Number(option.min) : 0;
        return value;
    }

    function stringValue() {
        var value = rawValue();
        return value === undefined || value === null ? "" : String(value);
    }

    function colorValue() {
        var value = rawValue();
        return value ? String(value) : String(Theme.accent);
    }

    function apply(value) {
        if (store && option)
            store.set(option.key, value);
    }

    function hasControlFocus() {
        var target = controlLoader.item;
        var current = row.Window.activeFocusItem;
        while (current) {
            if (current === target)
                return true;
            current = current.parent;
        }
        return false;
    }

    function syncControl(force) {
        if (controlLoader.item && typeof controlLoader.item.syncFromStore === "function")
            controlLoader.item.syncFromStore(force === true);
    }

    onOptionChanged: syncControl(true)

    Connections {
        target: row.store
        function onGenerationChanged() { row.syncControl(false); }
    }

    Connections {
        target: row.Window.window
        enabled: row.Window.window !== null

        // Defer blur resync one tick so synchronous editingFinished commits first.
        function onActiveFocusItemChanged() {
            if (!row.hasControlFocus()) {
                Qt.callLater(function () {
                    if (!row.hasControlFocus())
                        row.syncControl(false);
                });
            }
        }
    }

    Rectangle {
        visible: row.y > 0.5
        x: Theme.control.inset
        width: row.width - 2 * Theme.control.inset
        height: 1
        color: Theme.colors.sep
    }

    Column {
        id: labelCol

        x: Theme.control.inset
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0, row.width - x - controlLoader.width - Theme.control.inset - 14)
        spacing: 2

        Label {
            width: parent.width
            leftPadding: 0
            secondary: false
            font.pixelSize: Theme.type.body
            text: row.option ? (row.option.label || row.option.key || "") : ""
        }

        Label {
            width: parent.width
            leftPadding: 0
            visible: Boolean(row.option && row.option.note)
            font.pixelSize: Theme.type.footnote
            text: row.option && row.option.note ? String(row.option.note) : ""
        }
    }

    Loader {
        id: controlLoader

        anchors.right: parent.right
        anchors.rightMargin: Theme.control.inset
        anchors.verticalCenter: parent.verticalCenter

        sourceComponent: {
            var type = row.option ? row.option.type : "";
            if (type === "bool")
                return boolEditor;
            if (type === "enum")
                return enumEditor;
            if (type === "color")
                return colorEditor;
            if (type === "string")
                return stringEditor;
            return numberEditor;
        }
    }

    Component {
        id: boolEditor

        Toggle {
            label: row.option ? (row.option.label || row.option.key || "") : ""

            function syncFromStore(force) {
                checked = row.boolValue();
            }

            Component.onCompleted: syncFromStore(true)
            onToggled: value => row.apply(value)
        }
    }

    Component {
        id: enumEditor

        Dropdown {
            id: dd

            width: 180
            options: row.enumValues()
            label: row.option ? (row.option.label || row.option.key || "") : ""

            function syncFromStore(force) {
                if (!force && dd.popup.visible) return;
                var idx = row.enumIndex();
                if (dd.currentIndex !== idx)
                    dd.currentIndex = idx;
            }

            Component.onCompleted: syncFromStore(true)
            onActivated: index => {
                var values = row.enumValues();
                if (index >= 0 && index < values.length)
                    row.apply(values[index]);
            }

            Connections {
                target: dd.popup

                function onVisibleChanged() {
                    if (!dd.popup.visible)
                        dd.syncFromStore(false);
                }
            }
        }
    }

    Component {
        id: colorEditor

        ColorField {
            id: cf

            property string syncedValue: ""

            width: 150
            label: row.option ? (row.option.label || row.option.key || "") : ""

            function syncFromStore(force) {
                if (!force && row.hasControlFocus()) return;
                var next = row.colorValue();
                cf.syncedValue = next;
                // Re-arm ColorField.onValueChanged when invalid typing left value unchanged.
                if (cf.value === next && cf.current() !== next)
                    cf.value = "";
                cf.value = next;
            }

            Component.onCompleted: syncFromStore(true)
            onEditingFinished: v => {
                if (v === cf.syncedValue) return;
                cf.syncedValue = v;
                row.apply(v);
            }
        }
    }

    Component {
        id: stringEditor

        TextField {
            id: tf

            property string syncedText: ""

            width: 180
            placeholder: row.option && row.option.placeholder ? row.option.placeholder : ""

            function syncFromStore(force) {
                if (!force && row.hasControlFocus()) return;
                var next = row.stringValue();
                tf.syncedText = next;
                if (tf.text !== next)
                    tf.text = next;
            }

            Component.onCompleted: syncFromStore(true)
            onEditingFinished: {
                if (tf.text === tf.syncedText) return;
                tf.syncedText = tf.text;
                row.apply(tf.text);
            }
        }
    }

    Component {
        id: numberEditor

        Item {
            id: numWrap

            readonly property bool isInt: Boolean(row.option && row.option.type === "int")

            width: 240
            height: 34

            function syncFromStore(force) {
                sl.syncFromStore(force);
            }

            Slider {
                id: sl

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 54
                from: row.option && row.option.min !== undefined ? Number(row.option.min) : 0
                to: row.option && row.option.max !== undefined ? Number(row.option.max) : 100
                stepSize: row.option && row.option.step !== undefined ? Number(row.option.step) : 1
                label: row.option ? (row.option.label || row.option.key || "") : ""

                function syncFromStore(force) {
                    if (!force && sl.pressed) return;
                    sl.value = row.numberValue();
                }

                Component.onCompleted: syncFromStore(true)
                onMoved: v => {
                    var out = numWrap.isInt ? Math.round(v) : v;
                    sl.value = out;
                    row.apply(out);
                }
                onReleased: Qt.callLater(function () { sl.syncFromStore(false); })
            }

            Label {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 48
                leftPadding: 0
                horizontalAlignment: Text.AlignRight
                text: {
                    var v = sl.pressed ? sl.dragValue : sl.value;
                    return numWrap.isInt ? String(Math.round(v)) : Number(v).toFixed(2);
                }
            }
        }
    }
}
