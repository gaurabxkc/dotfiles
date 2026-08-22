pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Airplane mode.
//
// The one toggle with no native binding -- Quickshell has Networking and
// Bluetooth but nothing for rfkill as a whole -- so it shells out, which is
// what sway/scripts/airplane-toggle.sh did. That script can go with the sway
// package now.
Singleton {
    id: root

    property bool enabled: false

    Process {
        id: query
        running: true
        command: ["sh", "-c", "rfkill list | grep -q 'Soft blocked: yes' && echo on || echo off"]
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
        setter.command = ["rfkill", root.enabled ? "unblock" : "block", "all"];
        setter.running = true;
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: query.running = true
    }
}
