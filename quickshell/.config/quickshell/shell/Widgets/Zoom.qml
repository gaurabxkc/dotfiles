import QtQuick
import "root:/Services"

// Draws its children Tablet.zoom times bigger, filling its parent.
//
// The children lay out in an unzoomed box (parent size / zoom) and the whole
// box is scaled up, so every hard-coded row height, padding and font in the
// shell grows together without being touched, and input follows the drawing
// (Qt maps pointer and touch through the scale). A window that wraps its
// content in this multiplies its own size by Tablet.zoom.
Item {
    id: root

    default property alias content: inner.data
    property real zoom: Tablet.zoom

    anchors.fill: parent

    Item {
        id: inner

        width: root.width / root.zoom
        height: root.height / root.zoom
        scale: root.zoom
        transformOrigin: Item.TopLeft
    }
}
