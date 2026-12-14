// QtObject, not Item: this harness shadows QtQuick with a Timer-only module.
// The default data list lets the smoke declare the place-store FileView/Timer.
import QtQml

QtObject {
    default property list<QtObject> data
}
