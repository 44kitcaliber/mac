pragma Singleton
// Bit flags mirroring the PwNodeType values the services test.
import QtQuick

QtObject {
    enum Type { Sink = 1, Source = 2, Stream = 4, AudioOutStream = 8, AudioInStream = 16 }
}
