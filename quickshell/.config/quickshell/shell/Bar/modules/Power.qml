import QtQuick
import Quickshell.Io
import "root:/Config"
import "root:/Widgets"
import "root:/lib/Icons.js" as Icons

// Opens the power menu. Still the rofi script until the QML picker lands in
// phase 7, at which point this becomes an ipc call and nothing else changes.
Capsule {
    id: root


    Icon {
        anchors.verticalCenter: parent.verticalCenter
        text: Icons.power
        color: hover.hovered ? Theme.error : Theme.secondaryFixedDim
    }

    HoverHandler {
        id: hover
    }

    TapHandler {
        onTapped: menu.running = true
    }

    Process {
        id: menu
        command: ["sh", "-c", "~/.config/hypr/scripts/powermenu.sh"]
    }
}
