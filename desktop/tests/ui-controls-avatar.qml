import QtQuick
import UI
Item {
    id: root
    width: 200; height: 100
    Avatar { id: a1; source: "data:image/svg+xml;utf8,<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\"></svg>"; fallback: "A" }
    Avatar { id: a2; x: 80; source: "data:image/svg+xml;utf8,<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"64\" height=\"64\"><rect width=\"64\" height=\"64\" fill=\"red\"/></svg>"; fallback: "B" }
    Avatar { id: a3; x: 150; source: "file:///nonexistent/none.svg"; fallback: "C" }
    property bool opaqueShown: false
    // Swap a2 to a1's transparent source after a1 has decoded it: Qt serves the
    // cached image Ready-to-Ready, so no statusChanged may fire for the new picture.
    Timer { interval: 1000; running: true; onTriggered: {
        root.opaqueShown = a2.hasImage;
        a2.source = a1.source } }
    Timer { interval: 1800; running: true; onTriggered: {
        var ok1 = !a1.hasImage, ok2 = root.opaqueShown, ok3 = !a2.hasImage, ok4 = !a3.hasImage;
        console.log((ok1 ? "ok" : "FAIL") + " transparent falls back");
        console.log((ok2 ? "ok" : "FAIL") + " opaque shows");
        console.log((ok3 ? "ok" : "FAIL") + " cached swap re-probes");
        console.log((ok4 ? "ok" : "FAIL") + " missing falls back");
        Qt.exit(ok1 && ok2 && ok3 && ok4 ? 0 : 1) } }
}
