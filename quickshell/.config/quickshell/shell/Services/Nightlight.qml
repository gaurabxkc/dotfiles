pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Warm screen tint, via the existing script.
//
// Kept as a Process call rather than reimplemented: nightlight.sh already
// documents why gammastep has to run resident under Hyprland (wlr-gamma-control
// hands the ramp back the moment the client disconnects, so -O does nothing),
// and it is already the single implementation both the bind and the panel call.
Singleton {
    id: root

    readonly property string script: Quickshell.env("HOME") + "/.config/hypr/scripts/nightlight.sh"

    property bool enabled: false

    Process {
        id: query
        running: true
        // The script's own contract: `status` prints on|off. Deliberately not
        // a pgrep -- "is gammastep alive" is the script's internal definition of
        // on, and duplicating it here is how the panel and the keybind drifted
        // apart last time.
        command: [root.script, "status"]
        stdout: StdioCollector {
            onStreamFinished: root.enabled = text.trim() === "on"
        }
    }

    Process {
        id: setter
        onExited: query.running = true
    }

    function toggle() {
        setter.running = false;
        setter.command = ["sh", "-c", root.script];
        setter.running = true;
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: query.running = true
    }
}
