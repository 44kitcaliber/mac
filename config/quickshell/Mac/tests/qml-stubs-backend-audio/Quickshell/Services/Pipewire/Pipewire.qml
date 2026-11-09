pragma Singleton
// Fake PipeWire singleton for the offscreen AudioService/BarFacade smokes.
// Every default and the whole graph are assignable; no PipeWire, no D-Bus.
import QtQuick

QtObject {
    property var defaultAudioSink: null
    property var defaultAudioSource: null
    property var nodes: FakeNodeModel { }
    property var links: ({ values: [] })
    property var linkGroups: ({ values: [] })
    property bool ready: true
    property var preferredDefaultAudioSink: null
    property var preferredDefaultAudioSource: null
}
