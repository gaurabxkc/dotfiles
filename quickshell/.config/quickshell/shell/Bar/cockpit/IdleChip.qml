import QtQuick
import Quickshell
import Quickshell.Wayland
import "root:/Config"
import "root:/Widgets"
import "root:/lib/Cockpit.js" as G

// idle_inhibitor: click to keep the session awake. Off at every start, as
// waybar's was.
Pill {
    id: root

    property bool inhibiting: false
    onClicked: inhibiting = !inhibiting

    IdleInhibitor {
        window: root.QsWindow.window
        enabled: root.inhibiting
    }

    Tip {
        item: root
        active: root.hovered
        x: root.pointerX
        y: root.pointerY
        text: root.inhibiting ? "Idle inhibited" : "Idle normal"
    }

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        text: root.inhibiting ? G.idleOn : G.idleOff
        color: root.inhibiting ? Theme.warning : Theme.outlineVariant
    }
}
