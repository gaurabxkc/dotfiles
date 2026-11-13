pragma Singleton

import Quickshell

// Whether the control centre is open, and which page: "" for the usual
// widgets, or "wifi" / "bluetooth" for those pages.
Singleton {
    property bool open: false
    property string page: ""

    function toggle() {
        open = !open;
        if (!open)
            page = "";
    }

    // Opens straight onto a page; on that page already, closes.
    function show(p) {
        if (open && page === p) {
            open = false;
            page = "";
            return;
        }
        page = p;
        open = true;
    }
}
