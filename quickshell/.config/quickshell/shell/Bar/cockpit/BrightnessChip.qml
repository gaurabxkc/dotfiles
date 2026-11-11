import QtQuick
import Quickshell
import "root:/Config"
import "root:/Services"
import "root:/Widgets"
import "root:/lib/Cockpit.js" as G

// group/brightness: the icon, and a slider behind it.
//
// Everything is on brightnessctl's -e4 curve, the one the brightness keys use.
// The icon ramps over 10..100 (the keys' floor); the slider runs 20..100 and,
// when something else has dimmed the panel below that, simply rests at its
// minimum without writing the hardware back up -- hypridle dims before it
// locks, and a slider that "corrected" that would undo the dimming.
Pill {
    id: root

    readonly property int pct: Brightness.percent

    Connections {
        target: BarSignals
        function onFired(n) {
            if (n === 7)
                Brightness.refresh();
        }
    }

    Reveal {
        open: root.hovered
        duration: 650

        BarSlider {
            value: (root.pct - 20) / 80
            onMoved: v => Brightness.setPercent(20 + v * 80)
        }

        handle: Item {
            id: icon

            height: parent.height
            // #custom-brightness-icon: margin-left 8, margin-right 12.
            implicitWidth: glyph.implicitWidth + 20

            Glyph {
                id: glyph
                x: 8
                anchors.verticalCenter: parent.verticalCenter
                text: {
                    const f = (root.pct - 10) / 90;
                    return G.brightness[Math.max(0, Math.min(2, Math.floor(f * 2 + 0.5)))];
                }
            }

            HoverHandler {
                id: hover
            }

            Tip {
                item: icon
                active: hover.hovered
                x: root.pointerX
                y: root.pointerY
                text: "Brightness " + root.pct + "%"
            }

            WheelHandler {
                onWheel: event => Quickshell.execDetached(["sh", "-c", "~/.config/hypr/scripts/brightness.sh " + (event.angleDelta.y > 0 ? "up" : "down")])
            }
        }
    }
}
