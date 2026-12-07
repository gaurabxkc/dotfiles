import QtQuick
import Quickshell
import "root:/Services"

// The edge gestures, tablet mode only:
//
//   swipe in from the left    previous workspace
//   swipe in from the right   next workspace
//   swipe up from the bottom  the overview (Apps in it, or a second swipe
//                             up, for the app grid)
//   swipe down on the bar     the control centre (Bar/Bar.qml)
//
// The workspace pair moves like the three-finger touchpad swipe in
// hypr/modules/input.lua: through occupied workspaces on this monitor.
Scope {
    id: root

    required property var modelData

    function workspace(step) {
        Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({workspace='e" + step + "'})"]);
    }

    LazyLoader {
        active: Tablet.active
        EdgeStrip {
            modelData: root.modelData
            edge: "left"
            onSwiped: root.workspace("-1")
        }
    }

    LazyLoader {
        active: Tablet.active
        EdgeStrip {
            modelData: root.modelData
            edge: "right"
            onSwiped: root.workspace("+1")
        }
    }

    // Not while the keyboard is up: its bottom row sits on this edge.
    LazyLoader {
        active: Tablet.active && !Osk.shown
        EdgeStrip {
            modelData: root.modelData
            edge: "bottom"
            onSwiped: Overview.show()
        }
    }
}
