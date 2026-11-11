pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// How many systemd units have failed, system and user together.
//
// waybar's systemd-failed-units listened on D-Bus. Quickshell has no generic
// D-Bus client, so this asks systemctl, which costs two short processes every
// 30 seconds and nothing in between.
Singleton {
    id: root

    property int failed: 0

    Process {
        id: proc
        command: ["sh", "-c", "s=$(systemctl list-units --state=failed --no-legend --plain 2>/dev/null | grep -c .); u=$(systemctl --user list-units --state=failed --no-legend --plain 2>/dev/null | grep -c .); echo $((s + u))"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const n = parseInt(text, 10);
                if (!isNaN(n))
                    root.failed = n;
            }
        }
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: proc.running = true
    }
}
