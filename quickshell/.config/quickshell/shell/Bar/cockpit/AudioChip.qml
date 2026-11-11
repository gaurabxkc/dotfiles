import QtQuick
import Quickshell
import "root:/Config"
import "root:/Services"
import "root:/Widgets"
import "root:/lib/Cockpit.js" as G
import "root:/lib/Fmt.js" as Fmt

// group/audio: output icon; slider and microphone state behind it.
Pill {
    id: root

    readonly property int pct: Math.round(Audio.volume * 100)

    // #pulseaudio: margin-left 8, margin-right 12 -- both the output icon and
    // the microphone, which is the same module type under another name.
    component Mark: Item {
        id: mark

        property alias text: glyph.text
        property string tip: ""

        height: parent.height
        implicitWidth: glyph.implicitWidth + 20

        Glyph {
            id: glyph
            x: 8
            anchors.verticalCenter: parent.verticalCenter
        }

        HoverHandler {
            id: hover
        }

        Tip {
            item: glyph
            active: hover.hovered && mark.tip !== ""
            x: root.pointerX
            y: root.pointerY
            text: mark.tip
        }

        // Scrolling either one moves the output volume a point at a time.
        WheelHandler {
            onWheel: event => Audio.setVolume(Audio.volume + (event.angleDelta.y > 0 ? 0.01 : -0.01))
        }
    }

    Reveal {
        open: root.hovered
        duration: 650

        BarSlider {
            value: Audio.volume
            onMoved: v => Audio.setVolume(v)
        }

        Mark {
            text: Audio.sourceMuted ? G.micMuted : G.mic
            tip: Audio.sinkName
        }

        handle: Mark {
            text: Audio.muted ? G.volumeMuted : Audio.headphones ? G.headphone : Fmt.step(G.volume, root.pct, 100)
            tip: "Output: " + root.pct + "%"

            TapHandler {
                onTapped: Quickshell.execDetached(["pavucontrol"])
            }
        }
    }
}
