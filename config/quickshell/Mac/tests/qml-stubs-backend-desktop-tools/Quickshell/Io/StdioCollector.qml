// Fake StdioCollector: plain text plus the completion signal Process.finish
// raises after filling it.
import QtQml

QtObject {
    property string text: ""
    signal streamFinished()
}
