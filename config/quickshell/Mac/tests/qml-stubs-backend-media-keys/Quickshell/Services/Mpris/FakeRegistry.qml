// Writable stand-in for the MPRIS object model: `values` plus the change
// notification the service binding follows. Tests replace the list; they do
// not mutate the registry list in place.
import QtQuick

QtObject {
    property var values: []
}
