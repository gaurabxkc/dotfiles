import QtQuick
import "root:/Config"

// The GtkScale inside the volume and brightness drawers, from tokens/slider.css:
//
//   #slider         margin 4px 5px, padding 0 2px
//   trough          min-width 80, min-height 10, radius 10, @outline_variant
//   highlight       min-height 10, radius 10, @secondary_fixed_dim
//   slider (knob)   12 x 12, margin -2px 0, round, @primary
//
// A GtkScale keeps the knob inside the trough, so its centre travels from half
// a knob in to half a knob short of the end, and the highlight stops at the
// knob's centre.
Item {
    id: root

    property real value: 0      // 0..1
    signal moved(real value)

    readonly property int troughX: 7
    readonly property int troughW: 80
    readonly property int knob: 12

    implicitWidth: troughW + 14
    height: parent ? parent.height : 0

    readonly property real fraction: Math.max(0, Math.min(1, value))
    readonly property real knobX: troughX + fraction * (troughW - knob)

    Rectangle {
        x: root.troughX
        anchors.verticalCenter: parent.verticalCenter
        width: root.troughW
        height: 10
        radius: 5
        color: Theme.outlineVariant
    }

    Rectangle {
        x: root.troughX
        anchors.verticalCenter: parent.verticalCenter
        width: root.knobX - root.troughX + root.knob / 2
        height: 10
        radius: 5
        color: Theme.secondaryFixedDim
    }

    Rectangle {
        x: root.knobX
        anchors.verticalCenter: parent.verticalCenter
        width: root.knob
        height: root.knob
        radius: root.knob / 2
        color: Theme.primary
    }

    function at(x) {
        return Math.max(0, Math.min(1, (x - troughX - knob / 2) / (troughW - knob)));
    }

    TapHandler {
        onTapped: p => root.moved(root.at(p.position.x))
    }

    DragHandler {
        target: null
        onCentroidChanged: if (active)
            root.moved(root.at(centroid.position.x))
    }

    WheelHandler {
        onWheel: e => root.moved(root.fraction + (e.angleDelta.y > 0 ? 0.01 : -0.01))
    }
}
