import QtQuick
import "root:/Services"

// Attaches a tooltip to a module.
//
// Non-visual on purpose: modules drop one of these in as a child and it takes
// no space in the Row it lands in. The module supplies its own hover state,
// which Capsule already tracks, so nothing here has to duplicate hit testing.
QtObject {
    id: root

    property Item item
    property string text: ""
    property bool active: false
    // GTK's hover timeout.
    property int delay: 500
    // Pointer x in window coordinates, when the owner knows it.
    property real x: -1
    property real y: -1
    property bool mono: false

    readonly property Timer timer: Timer {
        interval: root.delay
        onTriggered: Tooltip.show(root.item, root.text, root.x, root.mono, root.y)
    }

    onActiveChanged: {
        if (active) {
            timer.restart();
        } else {
            timer.stop();
            Tooltip.hide(root.item);
        }
    }

    // Keep a shown tooltip current -- battery percentage and wifi signal both
    // move while the pointer sits still.
    onTextChanged: if (active && Tooltip.owner === item)
        Tooltip.show(item, text, x, mono, y)
}
