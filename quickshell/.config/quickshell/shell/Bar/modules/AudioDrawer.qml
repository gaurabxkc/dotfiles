import QtQuick
import "root:/Config"
import Quickshell.Io
import "root:/Services"
import "root:/Widgets"
import "root:/lib/Icons.js" as Icons
import "root:/lib/Fmt.js" as Fmt

// Icon, opening onto a volume slider and the microphone state.
Drawer {
    id: root

    // waybar ran pavucontrol on click. Pinning the drawer instead would take
    // that away, and the drawer already opens on hover.
    pinOnTap: false
    onHandleTapped: mixer.running = true

    Process {
        id: mixer
        command: ["pavucontrol"]
    }

    Tip {
        item: root
        active: root.hovered
        text: Audio.muted ? "Muted" : "Output " + Math.round(Audio.volume * 100) + "%<br>" + Audio.sinkName
    }

    // Scrolling the bar to change volume is muscle memory; waybar had it on
    // backlight and it is expected here too.
    WheelHandler {
        onWheel: event => Audio.setVolume(Audio.volume + (event.angleDelta.y > 0 ? 0.05 : -0.05))
    }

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
