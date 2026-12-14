// Fake MPRIS player. Playback state and capabilities are writable; every
// transport method records its name before optionally raising, so the smoke
// can assert exactly which call was made and that a raising call is contained.
import QtQuick

QtObject {
    property bool isPlaying: false
    property bool canPause: false
    property bool canTogglePlaying: false
    property bool canGoNext: false
    property bool canGoPrevious: false
    property bool canControl: true
    property string trackTitle: ""

    property bool throwPause: false
    property bool throwTogglePlaying: false
    property bool throwNext: false
    property bool throwPrevious: false

    property var calls: []

    function pause() {
        calls.push("pause");
        if (throwPause)
            throw new Error("fake pause failure");
    }
    function togglePlaying() {
        calls.push("togglePlaying");
        if (throwTogglePlaying)
            throw new Error("fake toggle failure");
    }
    function next() {
        calls.push("next");
        if (throwNext)
            throw new Error("fake next failure");
    }
    function previous() {
        calls.push("previous");
        if (throwPrevious)
            throw new Error("fake previous failure");
    }
}
