pragma Singleton
// Only the socket path is part of the title-bar service's request plumbing.
import QtQml

QtObject {
    readonly property string requestSocketPath: "/tmp/lerp-titlebar-test.sock"
}
