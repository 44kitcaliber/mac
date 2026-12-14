pragma Singleton
// Fake MPRIS root. `players` is writable so the smoke can model both an
// absent registry and a present one whose `values` list is replaced.
import QtQuick

QtObject {
    property var players: FakeRegistry { }
}
