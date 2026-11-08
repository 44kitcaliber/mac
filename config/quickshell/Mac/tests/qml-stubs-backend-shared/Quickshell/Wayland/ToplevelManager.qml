pragma Singleton
// Writable toplevel model. Fixtures are plain JS objects with appId, title,
// address, workspace, lastIpcObject and optional close()/activate() methods.
import QtQml

QtObject {
    property var activeToplevel: null
    property var toplevels: ({ values: [] })
}
