pragma Singleton
// Fake live PipeWire graph. Assigning linkGroups (or its values) is the only
// trigger; no PipeWire daemon, D-Bus or socket is involved.
import QtQml

QtObject {
    property var linkGroups: ({ values: [] })
    property var nodes: ({ values: [] })
    property var links: ({ values: [] })
    property bool ready: true
}
