import QtQuick
import "root:/Config"
import "root:/Services"
import "root:/Widgets"
import "root:/lib/Icons.js" as Icons
import "root:/lib/Fmt.js" as Fmt

// Icon, opening onto a volume slider and the microphone state.
Drawer {
    id: root

    handle: Icon {
        text: Audio.muted ? Icons.volumeMuted : Audio.headphones ? Icons.headphones : Fmt.ramp(Icons.volume, Audio.volume)
        color: Audio.muted ? Theme.outlineVariant : Theme.secondaryFixedDim

        TapHandler {
            acceptedButtons: Qt.RightButton
            onTapped: Audio.toggleMute()
        }
    }

    content: Row {
        spacing: 8

        Slider {
            anchors.verticalCenter: parent.verticalCenter
            value: Audio.volume
            tint: Audio.muted ? Theme.outlineVariant : Theme.primary
            onMoved: v => Audio.setVolume(v)
        }

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            text: Audio.sourceMuted ? Icons.micMuted : Icons.mic
            color: Audio.sourceMuted ? Theme.error : Theme.secondaryFixedDim
            scale: 0.9

            TapHandler {
                onTapped: Audio.toggleSourceMute()
            }
        }
    }
}
