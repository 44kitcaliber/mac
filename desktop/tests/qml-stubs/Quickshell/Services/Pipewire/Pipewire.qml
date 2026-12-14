pragma Singleton
// Test stub for Quickshell.Services.Pipewire.
//
// Mirrors the real singleton's node/link models, default devices, writable
// preferred overrides and ready flag. The fake sink is a QtObject so a
// PwObjectTracker can hold it in a typed list.
import QtQuick

QtObject {
    // One fake sink so node consumers and PwObjectTracker see a live-looking node.
    readonly property QtObject defaultAudioSink: QtObject {
        readonly property string name: "test-sink"
        readonly property string description: "Test Sink"
        readonly property string nickname: "Test Sink"
        readonly property bool isSink: true
        readonly property bool isStream: false
        readonly property bool ready: true
        readonly property var properties: ({})
        readonly property QtObject audio: QtObject {
            property bool muted: false
            property real volume: 0.5
        }
    }
    readonly property var defaultAudioSource: null
    readonly property var nodes: ({ values: [defaultAudioSink] })
    readonly property var links: ({ values: [] })
    readonly property var linkGroups: ({ values: [] })
    readonly property bool ready: true
    property var preferredDefaultAudioSink: null
    property var preferredDefaultAudioSource: null
}
