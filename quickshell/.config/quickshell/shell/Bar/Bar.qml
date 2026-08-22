import QtQuick
import Quickshell
import Quickshell.Wayland
import "root:/Config"
import "root:/Widgets"

// PROVISIONAL -- phase 1/2 scaffolding.
//
// Anchored to the bottom and excluded from the layout on purpose: waybar still
// owns the top edge and its exclusive zone while the modules are being ported,
// and having both bars on screen at once is the point. It is the reference to
// match, pixel for pixel. Phase 3 flips this to the top, turns the exclusion
// back on, and BarLayout takes over the module arrangement.
PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    // The namespace the layer rules in hypr/modules/decorations.lua target.
    WlrLayershell.namespace: "quickshell:bar"

    anchors {
        left: true
        right: true
        bottom: true
    }

    implicitHeight: Sizing.height
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    Row {
        anchors.centerIn: parent
        spacing: Sizing.spacing

        // Reads the live palette out loud. Run `theme-set dracula` and this
        // capsule renames and recolours itself without a restart -- which is the
        // entire thesis of the migration, on screen.
        Capsule {
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Theme.name + " · " + Sizing.name + " · " + Fonts.profile.NAME
                color: Theme.secondaryFixedDim
                font.families: Fonts.uiFamilies
                font.pointSize: Fonts.size
                font.weight: Fonts.weight
            }
        }

        Capsule {
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDateTime(clock.date, "ddd d MMM  HH:mm:ss")
                color: Theme.secondaryFixedDim
                font.families: Fonts.uiFamilies
                font.pointSize: Fonts.size
                font.weight: Fonts.weight
            }
        }
    }
}
