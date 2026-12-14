pragma Singleton
import QtQuick

QtObject {
    property var commands: []
    function sh(cmd) { commands.push(cmd); }
}
