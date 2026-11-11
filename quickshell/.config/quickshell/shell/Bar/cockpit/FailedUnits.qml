import QtQuick
import "root:/Config"
import "root:/Services"
import "root:/Widgets"
import "root:/lib/Cockpit.js" as G

// systemd-failed-units: nothing until a unit fails, then the count in red.
Pill {
    id: root

    shown: Units.failed > 0

    Tip {
        item: root
        active: root.hovered
        x: root.pointerX
        y: root.pointerY
        text: Units.failed + (Units.failed === 1 ? " failed unit" : " failed units")
    }

    IconText {
        anchors.verticalCenter: parent.verticalCenter
        icon: G.failed
        value: String(Units.failed)
        tint: Theme.error
    }
}
