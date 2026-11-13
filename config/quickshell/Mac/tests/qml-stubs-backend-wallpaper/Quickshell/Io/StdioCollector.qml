// Fake StdioCollector: plain text plus the completion signal Process.finish
// raises after filling it.
import QtQuick

QtObject {
    property string text: ""
    signal streamFinished()
}
