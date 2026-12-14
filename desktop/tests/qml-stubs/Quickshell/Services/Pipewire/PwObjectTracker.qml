// Test stub for Quickshell.Services.Pipewire.PwObjectTracker.
//
// The real property is a writable QObjectList that refs tracked Pipewire
// objects, keeps them alive and may contain nulls. This typed list mirrors the
// assignable, null-tolerant list shape and seeds one node; it cannot model
// ref/unref lifetime or removal on object destruction.
import QtQuick

QtObject {
    property list<QtObject> objects: [Pipewire.defaultAudioSink]
}
