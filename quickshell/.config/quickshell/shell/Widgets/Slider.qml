import QtQuick
import "root:/Config"

// The horizontal slider the audio and brightness drawers open onto.
//
// outline_variant for the trough is deliberate and is the same choice the
// stylesheet documents: it doubles as the empty-workspace colour, and a
// background shade there fell below 2:1 on several palettes.
Item {
    id: root

    property real value: 0
    property real minimum: 0
    property real maximum: 1
    property color tint: Theme.primary

    signal moved(real value)

    implicitWidth: 90
    implicitHeight: 14

    Rectangle {
        id: trough
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 4
        radius: 2
        color: Theme.outlineVariant
        opacity: 0.5
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: trough.width * Math.max(0, Math.min(1, (root.value - root.minimum) / (root.maximum - root.minimum)))
        height: 4
        radius: 2
        color: root.tint

        Behavior on width {
            NumberAnimation {
                duration: 80
            }
        }
    }

    Rectangle {
        x: trough.width * Math.max(0, Math.min(1, (root.value - root.minimum) / (root.maximum - root.minimum))) - width / 2
        anchors.verticalCenter: parent.verticalCenter
        width: 10
        height: 10
        radius: 5
        color: root.tint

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
