pragma Singleton
// Primary-screen double. The property-change signal is what ToneService
// listens to.
import QtQml
import Quickshell

QtObject {
    property string monitorPrimary: ""

    function primaryScreen() {
        var screens = Quickshell.screens;
        if (!screens || screens.length === 0) return null;
        if (monitorPrimary) {
            for (var i = 0; i < screens.length; i++) {
                if (screens[i].name === monitorPrimary) return screens[i];
            }
        }
        return screens[0];
    }
}
