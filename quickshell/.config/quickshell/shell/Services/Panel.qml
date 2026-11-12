pragma Singleton

import Quickshell

// Whether the control centre is open. One panel, on the focused screen.
Singleton {
    property bool open: false

    function toggle() {
        open = !open;
    }
}
