// Offscreen UI smoke: load the shared controls outside Quickshell. This is
// not a visual regression; it proves the QML module and controls instantiate
// under a real Qt Quick runtime.
import QtQuick
import UI

Item {
    width: 720
    height: 480

    Card {
        x: 16; y: 16; width: 320; height: 120
        Column {
            x: 14; y: 12; spacing: 8
            Label { text: "UI smoke" }
            Field { width: 280; title: "Field"; subtitle: "Subtitle" }
        }
    }
    Toggle { x: 360; y: 20 }
    Slider { x: 360; y: 60; width: 220 }
    Segmented { x: 360; y: 100; model: ["One", "Two"] }
    Dropdown { x: 360; y: 140; width: 180; options: ["A", "B"] }
    SearchField { x: 16; y: 160; width: 260 }
    NavRow { x: 16; y: 210; width: 260; label: "Nav" }
    ScrollArea { x: 16; y: 300; width: 320; height: 120 }
    Button { x: 360; y: 190; text: "Button" }

    Component.onCompleted: Qt.quit()
}
