pragma Singleton
import QtQuick

QtObject {
    property string opened: ""
    function openFiles(p) { opened = p; }
}
