pragma Singleton

import Quickshell

// Whether the control centre is open, and which page: "" for the usual
// widgets, or "wifi" / "bluetooth" for those pages.
Singleton {
    property bool open: false
    property string page: ""

    // When a click outside closed it. A click on the bar's bell is also a
    // click outside, so without this the bell would close the panel through
    // the focus grab and then reopen it through its own toggle.
    property double dismissedAt: 0

    function dismiss() {
        if (!open)
            return;
        open = false;
        page = "";
        dismissedAt = Date.now();
    }

    function toggle() {
        if (!open && Date.now() - dismissedAt < 250)
            return;
        open = !open;
        if (!open)
            page = "";
    }

    // Opens straight onto a page; on that page already, closes.
    function show(p) {
        if (!open && Date.now() - dismissedAt < 250)
            return;
        if (open && page === p) {
            open = false;
            page = "";
            return;
        }
        page = p;
        open = true;
    }
}
