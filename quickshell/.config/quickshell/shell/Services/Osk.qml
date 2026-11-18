pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "root:/Services"

// The on-screen keyboard (wvkbd, run by desk-osk) as the shell sees it.
//
// desk-osk does the showing and hiding and fires bar signal 10 after every
// change, which is when this looks again. While the keyboard is up it also
// checks every few seconds, so a wvkbd that dies on its own does not leave
// the dismiss handle (Touch/OskHandle.qml) floating over nothing.
Singleton {
    id: root

    property bool shown: false

    readonly property string script: Quickshell.env("HOME") + "/.config/desk/bin/desk-osk"

    function toggle() {
        Quickshell.execDetached([script, "toggle"]);
    }
    function show() {
        Quickshell.execDetached([script, "show"]);
    }
    function hide() {
        root.shown = false;
        Quickshell.execDetached([script, "hide"]);
    }

    function check() {
        if (!probe.running)
            probe.running = true;
    }

    Process {
        id: probe
        command: ["pgrep", "-x", "wvkbd-mobintl"]
        running: true
        onExited: code => root.shown = code === 0
    }

    Timer {
        interval: 3000
        repeat: true
        running: root.shown
        onTriggered: root.check()
    }

    Connections {
        target: BarSignals
        function onFired(n) {
            if (n === 10)
                root.check();
        }
    }
}
