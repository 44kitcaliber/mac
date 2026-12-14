// Scope accepts child objects. The services under test declare Process,
// Timer and IpcHandler children, which a bare QtObject root would reject.
import QtQml

QtObject {
    default property list<QtObject> data
}
