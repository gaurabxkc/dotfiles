import QtQuick
import "root:/Config"

// The horizontal slider the audio and brightness drawers open onto.
//
// Metrics from slider.css: trough 10px tall and at least 80 wide, fully
// rounded; the filled part is secondary_fixed_dim, NOT the accent; the knob is
// 12px and is the only part that uses primary. The first pass drew a 4px hairline
// with an accent fill, which read as a progress bar rather than a control.
//
// outline_variant for the trough is the stylesheet's documented choice: it
// doubles as the empty-workspace colour, where a background shade fell below
// 2:1 on several palettes.
Item {
    id: root

    property real value: 0
    property real minimum: 0
    property real maximum: 1
    property color tint: Theme.secondaryFixedDim
    property color knobColor: Theme.primary

    signal moved(real value)

    implicitWidth: 90
    implicitHeight: 14

    readonly property real fraction: Math.max(0, Math.min(1, (value - minimum) / (maximum - minimum)))

    Rectangle {
        id: trough

        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 10
        radius: 5
        color: Theme.outlineVariant
        opacity: 0.45
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(height, trough.width * root.fraction)
        height: 10
        radius: 5
        color: root.tint

        Behavior on width {
            NumberAnimation {
                duration: 80
            }
        }
    }

    Rectangle {
        x: trough.width * root.fraction - width / 2
        anchors.verticalCenter: parent.verticalCenter
        width: 12
        height: 12
        radius: 6
        color: root.knobColor

        Behavior on x {
            NumberAnimation {
                duration: 80
            }
        }
    }

    function positionToValue(x) {
        const f = Math.max(0, Math.min(1, x / root.width));
        return root.minimum + f * (root.maximum - root.minimum);
    }

    TapHandler {
        onTapped: eventPoint => root.moved(root.positionToValue(eventPoint.position.x))
    }

    DragHandler {
        target: null
        onCentroidChanged: if (active)
            root.moved(root.positionToValue(centroid.position.x))
    }
}
