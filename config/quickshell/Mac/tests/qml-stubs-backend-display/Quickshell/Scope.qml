// Scope accepts child objects. DisplayService declares FileView and Timer
// children, which a bare QtObject root would reject.
import QtQml

QtObject {
    default property list<QtObject> data
}
