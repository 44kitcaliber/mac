import QtQuick
import "../../testlib/Fixture.js" as F
import "../../testlib/Registry.js" as Reg

Item {
    id: proc
    property var command: []
    property bool running: false
    property StdioCollector stdout: StdioCollector {}

    onRunningChanged: {
        if (running) {
            Reg.record("process", command);
            reply.start();
        }
    }

    function replyText() {
        var out = F.fixture.out;
        var name = proc.command[3];
        return out && out[name] !== undefined ? out[name] : "";
    }

    Timer {
        id: reply
        interval: 5
        onTriggered: {
            proc.stdout.text = proc.replyText();
            proc.stdout.streamFinished();
            proc.running = false;
        }
    }
}
