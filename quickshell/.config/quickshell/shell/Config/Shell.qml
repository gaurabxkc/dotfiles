pragma Singleton

import Quickshell

// Preview mode exists for one job: checking the bar against the thing it
// replaces. `QS_PREVIEW=1 qs -c shell` puts the bar on the BOTTOM edge with no
// exclusive zone and a flat black backdrop, so it can sit under a live waybar
// and be captured and measured against it.
//
// It is an environment variable on a hand-started process and nothing else
// reads it. That is deliberate: the shell.conf switch this replaced was parsed
// by five files and left swaync masked for five days (docs/19).
Singleton {
    readonly property bool preview: Quickshell.env("QS_PREVIEW") === "1"
    readonly property bool primary: !preview
}
