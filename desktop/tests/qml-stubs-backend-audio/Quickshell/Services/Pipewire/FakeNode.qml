// Fake PipeWire node. type stays undefined unless a test sets it, so the
// services' isSink fallback can be exercised; audio null is a node with no
// audio interface.
import QtQuick

QtObject {
    property var id: 0
    property string name: ""
    property string description: ""
    property bool isSink: false
    property bool isStream: false
    property var type: undefined
    property var audio: null
    property var properties: ({})
}
