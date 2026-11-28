// PwObjectTracker only keeps links alive; no public output is read. It is an
// object type, not a singleton.
import QtQml

QtObject {
    property var objects: []
}
