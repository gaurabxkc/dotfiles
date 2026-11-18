import QtQuick
import Quickshell
import Quickshell.Wayland
import "root:/Services"

// A thin strip on one screen edge that turns a finger swiping inward into an
// action. Only mapped in tablet mode, so it never steals a pixel from the
// pointer with the lid open.
//
// Touch on Wayland is an implicit grab: once a finger lands on this surface,
// every motion of that finger comes here until it lifts, even far outside the
// strip. So the strip can be a few pixels wide and still see the whole swipe.
//
// The action fires the moment the swipe passes `reach`, not on release, so it
// feels attached to the finger. A tap that never moves is lost to the strip --
// the price of an edge, and why the strips are thin.
PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    // "left", "right" or "bottom". The top edge is the bar's: it handles its
    // own downward swipe (Bar/Bar.qml).
    property string edge: "left"
    property real thickness: 8
    property real reach: 70
    signal swiped

    readonly property bool vertical: edge === "bottom"

    WlrLayershell.namespace: "quickshell:edge-" + edge
    // Overlay, so the gestures still work over a fullscreen window, which is
    // where a tablet spends most of its time.
    WlrLayershell.layer: WlrLayer.Overlay

    anchors {
        left: edge !== "right"
        right: edge !== "left"
        bottom: true
        top: edge !== "bottom"
    }
    implicitWidth: vertical ? 0 : thickness
    implicitHeight: vertical ? thickness : 0
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    // How far the finger has come inward, in logical px.
    readonly property real inward: {
        const t = drag.translation;
        return edge === "left" ? t.x : edge === "right" ? -t.x : -t.y;
    }
    property bool fired: false

    onInwardChanged: if (drag.active && !fired && inward > reach) {
        fired = true;
        root.swiped();
    }

    DragHandler {
        id: drag
        target: null
        acceptedDevices: PointerDevice.TouchScreen
        dragThreshold: 4
        onActiveChanged: if (active)
            root.fired = false
    }
}
