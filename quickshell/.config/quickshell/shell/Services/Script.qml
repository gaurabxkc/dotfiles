import QtQuick
import Quickshell.Io
import "root:/Services"

// One waybar custom module: run a command, read a line of JSON back.
//
// Covers "interval": N (seconds, 0 means once) and "signal": N. `text` empty
// means the module hides, which is the rule waybar applied to custom modules.
Item {
    id: root

    property var command: []
    property int interval: 0
    property int signalNo: -1

    property string text: ""
    property string cls: ""
    property string tooltip: ""

    function refresh() {
        if (!proc.running)
            proc.running = true;
        else
            again = true;
    }

    property bool again: false

    Process {
        id: proc
        command: root.command
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const line = text.trim().split("\n")[0] || "";
                let o = {};
                try {
                    o = line ? JSON.parse(line) : {};
                } catch (e) {
                    o = { text: line };
                }
                root.text = o.text || "";
                root.cls = Array.isArray(o["class"]) ? o["class"].join(" ") : (o["class"] || "");
                root.tooltip = o.tooltip || "";
            }
        }
        onExited: if (root.again) {
            root.again = false;
            running = true;
        }
    }

    Timer {
        interval: Math.max(1, root.interval) * 1000
        running: root.interval > 0
        repeat: true
        onTriggered: root.refresh()
    }

    Connections {
        target: BarSignals
        function onFired(n) {
            if (n === root.signalNo)
                root.refresh();
        }
    }
}
