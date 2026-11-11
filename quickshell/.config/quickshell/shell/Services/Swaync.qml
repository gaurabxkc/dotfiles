pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The bell's state, while swaync is still the notification daemon.
//
// `swaync-client -swb` is exactly what waybar's custom/tray-arrow ran: it stays
// connected and prints one JSON line per change, with `alt` naming the state
// (none, notification, dnd-none, dnd-notification, inhibited-...). Stage 4
// replaces swaync and this file goes with it.
Singleton {
    id: root

    property string alt: "none"
    property string cls: ""

    Process {
        id: proc
        command: ["swaync-client", "-swb"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                try {
                    const o = JSON.parse(line);
                    root.alt = o.alt || "none";
                    root.cls = o["class"] || "";
                } catch (e) {}
            }
        }
        // swaync restarts on a theme switch; come back when it does.
        onExited: retry.restart()
    }

    Timer {
        id: retry
        interval: 2000
        onTriggered: proc.running = true
    }
}
