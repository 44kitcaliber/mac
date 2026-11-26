import QtQuick

// Page-facing bar model stand-in. A null target remains a usable object, which
// is the only model property the context contract pins.
QtObject {
    property var target: null
    property var icons: target && target.icons ? target.icons : []
    property var order: target && target.order ? target.order : []
}
