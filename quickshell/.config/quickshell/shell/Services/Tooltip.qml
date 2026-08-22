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

    function show(item, body) {
        if (!item || !body)
            return;
        root.owner = item;
        root.text = body;

        // Centre of the module, in the coordinates of its window's root item --
        // which for a full-width bar anchored left is also the screen x.
        const p = item.mapToItem(null, 0, 0);
        root.anchorX = p.x + item.width / 2;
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
