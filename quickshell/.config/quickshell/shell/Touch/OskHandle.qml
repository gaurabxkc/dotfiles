import QtQuick
import Quickshell
import Quickshell.Wayland
import "root:/Config"
import "root:/Services"
import "root:/Widgets"

// The on-screen keyboard's dismiss button, sitting just above it.
//
// Replaces the one-button second waybar (waybar/osk-handle.jsonc) desk-osk
// used to spawn. The reasoning is unchanged: the keyboard is on the overlay
// layer, so it shows over a fullscreen window, where the bar's keyboard
// button is hidden and SUPER+ALT+K cannot be typed with the hinge folded.
// Something on the same layer has to be able to put it away.
//
// Placement needs no arithmetic: a zero exclusive zone in Normal mode is still
// placed clear of the zones others claim, so the compositor stacks this on top
// of wvkbd's, in either orientation.
PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    WlrLayershell.namespace: "quickshell:osk-handle"
    WlrLayershell.layer: WlrLayer.Overlay

    anchors.bottom: true
    margins.bottom: 6
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0

    // ~15 x 9 mm of glass at scale 1.2: the button you reach for when
    // nothing else on screen can be reached.
    implicitWidth: 84
    implicitHeight: 48
    color: "transparent"

    Rectangle {
        anchors.fill: parent
        radius: Style.rLarge
        color: tap.pressed ? Style.accent : Style.s1
        border.width: Style.outlineWidth
        border.color: Style.outline

        Glyph {
            anchors.centerIn: parent
            // keyboard-off, not the bar's keyboard: this one only dismisses.
            text: "\u{F0310}"
            pt: 15
            color: tap.pressed ? Style.menuInk : Style.ink
        }

        TapHandler {
            id: tap
            onTapped: Osk.hide()
        }
    }
}
