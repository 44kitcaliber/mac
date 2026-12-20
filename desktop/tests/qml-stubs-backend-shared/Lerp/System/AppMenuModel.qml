// Inert menu model: records its source properties and exposes no items.
import QtQml

QtObject {
    property string type: ""
    property string service: ""
    property string path: ""
    property string menubarPath: ""
    property string appMenuPath: ""
    property string appId: ""
    property string applicationPath: ""
    property string windowPath: ""
    readonly property var items: []
    readonly property int count: 0
    readonly property int revision: 0
}
