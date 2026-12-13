import QtQuick
import "../../../testlib/Fixture.js" as F
import "../../../testlib/Registry.js" as Reg

Item {
    id: pam
    property string config: ""
    property string configDirectory: ""
    property string message: ""
    property bool messageIsError: false
    property bool responseRequired: false
    property bool responseVisible: false
    property bool active: false
    property var responses: []
    property int promptIdx: 0

    signal pamMessage()
    signal completed(int result)
    signal error(int error)

    Component.onCompleted: Reg.pam = pam

    function promptList() {
        return Array.isArray(F.fixture.pam.prompts)
            ? F.fixture.pam.prompts
            : [{ message: "", isError: false, responseRequired: true, responseVisible: false }];
    }

    function nextStep() {
        if (!active) return;
        var list = promptList();
        if (promptIdx < list.length) prompt.restart();
        else done.restart();
    }

    function start() {
        Reg.record("pam", ["start", config, configDirectory]);
        if (F.fixture.pam.start === false) return false;
        active = true;
        responses = [];
        promptIdx = 0;
        nextStep();
        return true;
    }

    function respond(text) {
        if (!active || !responseRequired) return;
        responseRequired = false;
        responses.push(text);
        Reg.record("pam", ["respond"]);
        nextStep();
    }

    function abort() {
        prompt.stop();
        done.stop();
        active = false;
        responseRequired = false;
        Reg.record("pam", ["abort"]);
    }

    function finish() {
        if (!active) return;
        var r = F.fixture.pam.result;
        if (r === "hang") return;
        active = false;
        responseRequired = false;
        if (r === "error") {
            pam.error(1);
            pam.completed(2);
        } else if (r === "maxtries") {
            pam.completed(3);
        } else {
            pam.completed(r === "success" ? 0 : 1);
        }
    }

    Timer {
        id: prompt
        interval: 20
        onTriggered: {
            if (!pam.active) return;
            var list = pam.promptList();
            var item = list[pam.promptIdx++];
            pam.message = item.message || "";
            pam.messageIsError = item.isError === true;
            pam.responseVisible = item.responseVisible === true;
            pam.responseRequired = item.responseRequired !== false;
            pam.pamMessage();
            if (!pam.responseRequired) pam.nextStep();
        }
    }

    Timer {
        id: done
        interval: 20
        onTriggered: pam.finish()
    }
}
