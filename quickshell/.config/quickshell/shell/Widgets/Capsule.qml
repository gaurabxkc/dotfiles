import QtQuick
import "root:/Config"

// One module pill.
//
// The bar window is transparent and every module floats in its own rounded
// capsule over the wallpaper -- the look the "capsules" bar profile is named
// for. Geometry comes from that profile, colour from the palette, so both track
// a live switch.
Rectangle {
    id: root

    default property alias content: row.data
    property int spacing: 6
    property bool hovered: hover.hovered

    implicitWidth: row.implicitWidth + Sizing.paddingH * 2
    implicitHeight: row.implicitHeight + Sizing.paddingV * 2
    radius: Sizing.capsuleRadius
    color: hovered ? Theme.surfaceContainerHigh : Theme.surfaceContainer

    Behavior on color {
        ColorAnimation {
            duration: 120
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: root.spacing
    }

    HoverHandler {
        id: hover
    }
}
