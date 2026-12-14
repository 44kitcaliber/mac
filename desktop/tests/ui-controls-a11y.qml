import QtQuick
import UI
Item {
    id: root
    width: 400; height: 400
    property var wdst: ({ preview: false, editing: false, hasPlayer: true, dark: true, fam: "sans" })
    property int rel: 0
    property var fails: []
    function check(n, ok) { if (!ok) fails.push(n); console.log((ok ? "ok " : "FAIL ") + n); }
    StatusRow { id: sr; busy: true }
    Slider { id: sl; y: 100; width: 200; from: 0; to: 100; value: 50; resetValue: 20; onReleased: root.rel++ }
    ScrollArea { id: sa; x: 200; y: 0; width: 150; height: 100
        Column { width: parent.width; Repeater { model: 20; Item { width: 10; height: 30 } } } }
    Item { id: fx; y: 150; width: 100; height: 100
        Flickable { id: fl; anchors.fill: parent; contentHeight: 2000 }
        LiquidScrollBar { id: sbar; flick: fl; anchors { right: parent.right; top: parent.top; bottom: parent.bottom } } }
    Timer { interval: 300; running: true; onTriggered: {
        check("status busy name", sr.Accessible.name === "Loading" && !sr.Accessible.ignored);
        // commit() is the keyboard/a11y gesture: emits moved+released, value stays owner-owned
        sl.commit(70); check("commit releases, value owner-owned", rel === 1 && sl.value === 50 && sl.canReset);
        sl.forceActiveFocus(); sl.nudge(1); check("nudge releases", rel === 2);
        sl.reset(); check("reset releases", rel === 3);
        check("reset accessible", sl.children.some(c => c.Accessible && c.Accessible.name === "Reset to default"));
        sa.contentY = 100; sa.ensureVisible(sa.flickable.contentItem.children[0].children[0].children[0].children[0]);
        sa.scrollBy(1e6); check("scroll clamp", sa.contentY === 600 - 100 + 0 || sa.contentY === 500);
        sa.scrollBy(-1e6); check("scroll up", sa.contentY === 0);
        check("sbar passthrough", sbar.opacity === 0);
        Qt.exit(fails.length ? 1 : 0) } }
}
