pragma Singleton

import Quickshell

// Whether the control centre is open. One flag, shared by every monitor's
// panel, so the toggle is unambiguous when there is more than one screen.
Singleton {
    id: root

    property bool open: false

    function toggle() {
        root.open = !root.open;
    }
}
