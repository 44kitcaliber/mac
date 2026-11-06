// Offscreen UI visual-regression sample. Rendered by
// tests/ui-visual under `qml6 -platform offscreen` with the software
// backend; it is not a compositor, Quickshell or Wayland test.
//
// The sample is deliberately static: fixed theme, fixed font, no clocks, no
// wallpapers, no random data and no motion at rest. The renderer waits for the
// controls to settle before grabbing the 720x480 frame and writing it to the
// path passed after `--` on the qml6 command line.
import QtQuick
import UI

Item {
    id: root
    width: 720
    height: 480

    readonly property var args: Qt.application.arguments
    function argValue(name) {
        for (var i = 0; i + 1 < args.length; ++i) {
            if (args[i] === name)
                return args[i + 1];
        }
        return "";
    }
    readonly property string outPath: argValue("--out") !== ""
                                      ? argValue("--out")
                                      : ((args.length > 0 && !/\.qml$/.test(args[args.length - 1]))
                                         ? args[args.length - 1]
                                         : "/tmp/lerp-ui-visual.png")

    // Fixed, reproducible tokens. Theme is writable precisely so a gallery or a
    // preview can pin it without the shell's settings store.
    Component.onCompleted: {
        Theme.dark = true;
        Theme.accent = "#0a84ff";
        Theme.reduceMotion = true;
        Theme.reduceTransparency = true;
        Theme.highContrast = false;
        Theme.fontFamily = "DejaVu Sans";
        Theme.glassEnabled = false;
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.colors.bg
    }

    Label {
        x: 16; y: 10
        width: parent.width - 32
        text: "UI visual sample"
        title: true
    }

    // Left column: settings rows (Card + Field + Toggle + Slider) and the
    // sidebar primitive (NavRow).
    Column {
        x: 16; y: 40
        width: 330
        spacing: 12

        Card {
            width: parent.width
            padding: 6
            spacing: 0

            Field {
                title: "Wi-Fi"
                subtitle: "Connected to Lerp"
                Toggle { checked: true }
            }
            Field {
                title: "Bluetooth"
                subtitle: "On"
                Toggle { checked: false }
            }
            Field {
                title: "Volume"
                Slider {
                    width: 150
                    value: 0.65
                }
            }
        }

        Card {
            width: parent.width
            padding: 4
            spacing: 3

            NavRow {
                label: "General"
                subtitle: "Appearance and sound"
                selected: true
            }
            NavRow {
                label: "Network"
                subtitle: "Wi-Fi, VPN"
            }
            NavRow {
                label: "Privacy"
                subtitle: "Permissions"
            }
        }
    }

    // Right column: enum, search and push buttons.
    Column {
        x: 370; y: 40
        width: 334
        spacing: 12

        Card {
            width: parent.width
            padding: 6
            spacing: 0

            Field {
                title: "Appearance"
                Segmented {
                    model: ["Light", "Dark", "Auto"]
                    currentIndex: 1
                }
            }
            Field {
                title: "Accent"
                Dropdown {
                    width: 150
                    options: ["Blue", "Purple", "Graphite"]
                    currentIndex: 0
                }
            }
            Field {
                title: "Search"
                SearchField {
                    width: 200
                    placeholder: "Search settings"
                }
            }
        }

        Card {
            width: parent.width
            padding: 10
            spacing: 0

            Item {
                width: parent.width
                height: 40

                Row {
                    x: 4
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    Button { text: "Apply"; variant: "primary" }
                    Button { text: "Cancel"; variant: "secondary" }
                    Button { text: "Reset"; variant: "destructive" }
                }
            }
        }
    }

    // Let bindings, font metrics and the controls' one-shot creation timers
    // settle before the single grab. Nothing here animates after that.
    Timer {
        interval: 800
        running: true
        repeat: false
        onTriggered: {
            root.grabToImage(function(img) {
                if (!img.saveToFile(root.outPath)) {
                    console.error("ui-visual: could not save " + root.outPath);
                    Qt.exit(1);
                    return;
                }
                Qt.quit();
            }, Qt.size(root.width, root.height));
        }
    }
}
