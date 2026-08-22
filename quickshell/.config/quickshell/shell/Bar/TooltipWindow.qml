import QtQuick
import Quickshell
import Quickshell.Wayland
import "root:/Config"
import "root:/Services"

// Draws the tooltip under the bar.
//
// Its own layer surface because the bar is 42px tall and a tooltip is not.
// Mapped only while something is shown and never reserving space, so it cannot
// disturb the desktop when idle.
PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    WlrLayershell.namespace: "quickshell:tooltip"
    WlrLayershell.layer: WlrLayer.Overlay

    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: Sizing.height + box.implicitHeight + 10
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    visible: Tooltip.shown

    // An empty input region. Without it this surface accepts pointer input
    // across the whole top of the screen while shown -- which swallows clicks
    // on the bar underneath, and worse, covers the very module being hovered,
    // so the hover drops, the tooltip hides, the hover returns, and it flickers
    // forever. It is a pure overlay and must be transparent to the pointer.
    mask: Region {}

    Rectangle {
        id: box

        // Clamped so a tooltip on the first or last capsule does not hang off
        // the edge of the screen.
        x: Math.max(6, Math.min(root.width - width - 6, Tooltip.anchorX - width / 2))
        y: Sizing.height + 4
        implicitWidth: label.implicitWidth + 24
        implicitHeight: label.implicitHeight + 16
        radius: 14
        color: Theme.surfaceContainer
        border.width: 1
        border.color: Theme.surfaceContainerHighest

        Text {
            id: label

            anchors.centerIn: parent
            text: Tooltip.text
            color: Theme.secondaryFixedDim
            font.family: Fonts.ui
            font.pointSize: Fonts.sizeSmall
            font.weight: Fonts.weight
            textFormat: Text.RichText
            horizontalAlignment: Text.AlignLeft
            lineHeight: 1.25
        }
    }
}
