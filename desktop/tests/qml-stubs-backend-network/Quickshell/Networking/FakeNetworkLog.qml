pragma Singleton
// Shared action recorder so tests can assert which live network/device object
// received a connect, PSK connect or disconnect.
import QtQuick

QtObject {
    property var entries: []

    function add(entry) { entries.push(entry); }
    function reset() { entries = []; }
}
