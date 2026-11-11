pragma Singleton

import QtQuick
import Quickshell

// What the bar is currently explaining.
//
// waybar had a rich tooltip on nearly every module -- battery time/health/
// cycles, wifi SSID and signal, the bluetooth device list, and a full calendar
// under the clock. Losing them was the largest functional regression in the
// port, and they are not decoration: the battery one is how you find out a cell
// is degrading, and the calendar is how you check a date without opening
// anything.
//
// One singleton rather than a popup per module, so only one can ever be up and
// the window that draws it can live outside the 42px-tall bar surface.
Singleton {
    id: root

    property string text: ""
    property real anchorX: 0
    property var owner: null

    readonly property bool shown: owner !== null && text !== ""

    property bool mono: false
    // Pointer y in window coordinates; -1 when the caller did not say.
    property real anchorY: -1

    // `x` is the pointer's x in window coordinates, when the caller knows it:
    // GTK hung a tooltip off the pointer, not off the widget. Without one it
    // falls back to the middle of the module. For a full-width bar anchored
    // left, window x is also screen x.
    function show(item, body, x, mono, y) {
        if (!item || !body)
            return;

        // The anchor is set once per tooltip. GTK does not chase the pointer
        // while a tooltip is up, and a battery reading that updates under a
        // still pointer must not jump sideways either.
        if (root.owner !== item) {
            const p = item.mapToItem(null, 0, 0);
            root.anchorX = x !== undefined && x >= 0 ? x : p.x + item.width / 2;
            root.anchorY = y !== undefined && y >= 0 ? y : -1;
        }
        root.owner = item;
        root.text = body;
        root.mono = mono === true;
    }

    // Renders a tooltip with no pointer involved. `hyprctl dispatch movecursor`
    // warps the cursor without delivering a motion event, so a hover cannot be
    // simulated from a script -- this is how the window itself gets tested.
    function preview(x, body) {
        root.owner = root;
        root.anchorX = x;
        root.text = body;
    }

    function hide(item) {
        // Guard against a stale hide arriving after another module has already
        // claimed the tooltip, which happens whenever the pointer crosses
        // directly from one capsule to the next.
        if (root.owner === item) {
            root.owner = null;
            root.text = "";
        }
    }
}
