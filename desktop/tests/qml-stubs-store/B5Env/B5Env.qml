pragma Singleton
import QtQuick

// The test runner rewrites configHome in its temp copy to a real /tmp path.
// Production files never import this module; only the B5 fakes do.
QtObject {
    readonly property string configHome: "/tmp/lerp-settings-store/config"
}
