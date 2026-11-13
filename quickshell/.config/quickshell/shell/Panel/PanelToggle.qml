import QtQuick
import Quickshell
import Quickshell.Io
import "root:/Config"
import "root:/Services"

// One swaync "toggle" button: run `command` on click, read the state back
// from `update-command`, which prints true or false. Polled while the panel
// is open, and straight after a click, as swaync did.
Tile {
    id: root

    property string command: ""
    property string updateCommand: ""
    property bool polling: true
    // A page this toggle opens: a chevron in the corner, or a right-click.
    property string page: ""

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

    Rectangle {
        visible: root.page !== ""
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 4
        width: 18
        height: 18
        radius: 5
        color: chevHover.hovered ? Style.s3 : "transparent"

        Text {
            anchors.centerIn: parent
            text: "\u{F0142}"
            font.family: Style.symbols
            font.pixelSize: 12
            color: root.active ? Style.accent : Style.inkSoft
        }

        HoverHandler {
            id: chevHover
        }

        TapHandler {
            onTapped: Panel.page = root.page
        }
    }

    TapHandler {
        acceptedButtons: Qt.RightButton
        enabled: root.page !== ""
        onTapped: Panel.page = root.page
    }
}
