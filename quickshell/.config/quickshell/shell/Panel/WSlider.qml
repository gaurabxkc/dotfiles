import QtQuick
import "root:/Config"
import "root:/Notifications"

// The GtkScale in the volume and backlight widgets, from tokens/slider.css:
// an 8px trough in text-dim, the accent highlight, and a 15px knob in
// text-hover with a 2px accent ring.
Item {
    id: root

    property real value: 0
    signal moved(real value)

    height: 19
    readonly property real knob: 19
    readonly property real f: Math.max(0, Math.min(1, value))
    readonly property real kx: f * (width - knob)

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: 0
        width: parent.width
        height: 8
        radius: 6
        color: Look.textDim
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: root.kx + root.knob / 2
        height: 8
        radius: 6
        color: Look.accent
    }

    Rectangle {
        x: root.kx
        anchors.verticalCenter: parent.verticalCenter
        width: root.knob
        height: root.knob
        radius: root.knob / 2
        color: Look.textPrimary
        border.width: 2
        border.color: Look.accent
    }

    function at(x) {
        return Math.max(0, Math.min(1, (x - knob / 2) / (width - knob)));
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
        onWheel: e => root.moved(root.f + (e.angleDelta.y > 0 ? 0.02 : -0.02))
    }
}
