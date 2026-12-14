import QtQuick
import QtMultimedia

Item {
    id: root

    property string video: ""
    property bool live: false
    property bool paused: false
    readonly property bool active: live && video !== ""

    Loader {
        id: loader

        anchors.fill: parent
        active: root.active

        sourceComponent: Item {
            anchors.fill: parent

            MediaPlayer {
                id: player

                source: "file://" + root.video
                loops: MediaPlayer.Infinite
                audioOutput: AudioOutput {
                    muted: true
                }
                videoOutput: output

                Component.onCompleted: {
                    if (!root.paused)
                        play();
                }

                onSourceChanged: {
                    if (!root.paused)
                        play();
                }
            }

            Connections {
                target: root

                function onPausedChanged() {
                    if (root.paused)
                        player.pause();
                    else
                        player.play();
                }
            }

            VideoOutput {
                id: output

                anchors.fill: parent
                fillMode: VideoOutput.PreserveAspectCrop
                visible: player.playbackState !== MediaPlayer.StoppedState && player.hasVideo
            }
        }
    }
}
