import QtQuick
import Quickshell
import "root:/Config"
import "root:/Widgets"
import "root:/lib/Cockpit.js" as G

// custom/logo. On this bar the Arch mark IS the power menu, so it carries the
// red-on-hover that custom/power has on the others.
Pill {
    id: root

    padL: 10
    padR: 12
    onClicked: Quickshell.execDetached(["sh", "-c", "~/.config/hypr/scripts/powermenu.sh"])

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        text: G.logo
        color: root.hovered ? Theme.error : Theme.primary

        Behavior on color {
            ColorAnimation {
                duration: 150
            }
        }
    }
}
