import QtQuick

// Page-facing dock model stand-in. A null target remains a usable object.
QtObject {
    property var target: null
    property var pins: target && target.pins ? target.pins : []
    property var hidden: target && target.hidden ? target.hidden : []
}
