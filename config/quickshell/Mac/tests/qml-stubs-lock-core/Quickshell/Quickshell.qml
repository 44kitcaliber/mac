pragma Singleton
import QtQml
import "../testlib/Fixture.js" as F
import "../testlib/Registry.js" as Reg

QtObject {
    property var screens: F.fixture.screens
    property bool watchFiles: true

    function env(name) {
        var v = F.fixture.env[name];
        return v === undefined || v === null ? "" : String(v);
    }

    function execDetached(argv) {
        Reg.record("detached", argv);
    }
}
