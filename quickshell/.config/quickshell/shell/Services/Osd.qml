pragma Singleton

import QtQuick
import Quickshell

// What the on-screen display is showing. osd.sh fills it over IPC after it
// changes the volume, the brightness, the mic or the power profile.
Singleton {
    id: root

    property string kind: ""
    property string glyph: ""
    property int value: 0          // 0..100
    property string label: ""
    property bool visible: false
    // Bumped on every show, so the window restarts its hide timer.
    property int serial: 0

    function show(k, g, v, l) {
        kind = k;
        glyph = g;
        value = Math.max(0, Math.min(100, v));
        label = l;
        visible = true;
        serial++;
    }
}
