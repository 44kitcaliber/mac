pragma Singleton
import QtQml
import "../../testlib/Fixture.js" as F
import "../../testlib/Registry.js" as Reg

QtObject {
    id: hypr
    property var focusedMonitor: F.fixture.focused ? { name: F.fixture.focused } : null

    Component.onCompleted: Reg.hyprland = hypr
}
