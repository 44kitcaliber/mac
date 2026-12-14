pragma Singleton
// The reason values the join failure handler compares; only NoSecrets is
// behaviourally distinct.
import QtQuick

QtObject {
    enum Type { None, NoSecrets, WrongPassword, Timeout, Unknown }
}
