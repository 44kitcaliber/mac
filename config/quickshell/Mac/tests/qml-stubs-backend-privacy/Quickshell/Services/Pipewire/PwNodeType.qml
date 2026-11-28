pragma Singleton
// Distinct bit flags: only the bit tests in computePrivacy matter here.
import QtQml

QtObject {
    enum Type {
        Sink = 1,
        Source = 2,
        Stream = 4,
        AudioOutStream = 8,
        AudioInStream = 16,
        Video = 32
    }
}
