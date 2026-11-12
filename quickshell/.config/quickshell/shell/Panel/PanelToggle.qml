import QtQuick
import Quickshell
import Quickshell.Io

// One swaync "toggle" button: run `command` on click, read the state back
// from `update-command`, which prints true or false. Polled while the panel
// is open, and straight after a click, as swaync did.
Tile {
    id: root

    property string command: ""
    property string updateCommand: ""
    property bool polling: true

    active: false
    onClicked: {
        runner.command = ["sh", "-c", root.command];
        runner.running = true;
        // Show the change at once; the read-back corrects it if it failed.
        root.active = !root.active;
    }

    Process {
        id: runner
        onExited: settle.restart()
    }

    Timer {
        id: settle
        interval: 400
        onTriggered: reader.running = true
    }

    Process {
        id: reader
        command: ["sh", "-c", root.updateCommand]
        running: root.updateCommand !== ""
        stdout: StdioCollector {
            onStreamFinished: root.active = text.trim() === "true"
        }
    }

    Timer {
        interval: 2000
        running: root.polling && root.updateCommand !== ""
        repeat: true
        onTriggered: reader.running = true
    }
}
