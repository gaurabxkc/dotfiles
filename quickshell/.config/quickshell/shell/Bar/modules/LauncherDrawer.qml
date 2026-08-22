import QtQuick
import Quickshell.Io
import "root:/Config"
import "root:/Widgets"
import "root:/lib/Icons.js" as Icons

// The distro glyph, opening onto eight app buttons.
//
// Same eight commands the custom/ modules ran, carried over verbatim including
// the two that were deliberately rewritten: nvim is wrapped in a terminal
// because launching a TUI bare gives a process with no terminal attached, and
// Office routes to the web app to agree with mimeapps.list.
Drawer {
    id: root

    property var apps: Icons.apps

    handle: Icon {
        text: root.apps[0].icon
        color: Theme.primary
    }

    content: Row {
        spacing: 10

        Repeater {
            model: root.apps.slice(1)

            Icon {
                required property var modelData
                anchors.verticalCenter: parent.verticalCenter
                text: modelData.icon
                color: hover.hovered ? Theme.primary : Theme.secondaryFixedDim

                HoverHandler {
                    id: hover
                }

                TapHandler {
                    onTapped: launcher.exec(modelData.exec)
                }
            }
        }
    }

    Process {
        id: proc
    }

    QtObject {
        id: launcher
        function exec(cmd) {
            if (!cmd)
                return;
            proc.running = false;
            proc.command = ["sh", "-c", cmd];
            proc.running = true;
        }
    }
}
