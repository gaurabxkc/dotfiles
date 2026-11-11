import QtQuick
import Quickshell
import "root:/Config"
import "root:/Services"
import "root:/Widgets"

// custom/doctor: shows only when desk-doctor found drift.
//
// The one capsule the bar profile does not reach. #custom-doctor is not in
// theme-set's shape list, so it keeps widget.css's own 4px 5px margin and
// 20px radius whatever the profile says, and it has no padding at all.
Pill {
    id: root

    shown: script.text !== ""
    marginH: 5
    marginV: 4
    radius: 20
    padL: 0
    padR: 0

    onClicked: Quickshell.execDetached(["sh", "-c", "~/.config/desk/bin/desk-menu system doctor"])

    Script {
        id: script
        command: ["sh", "-c", "~/.config/desk/bin/desk-doctor-status"]
        interval: 300
        signalNo: 9
    }

    Tip {
        item: root
        active: root.hovered
        x: root.pointerX
        y: root.pointerY
        text: script.tooltip
    }

    // One label, one size: "<icon> <count>". The icon is drawn from the symbol
    // face and the rest from the UI face, which is the split fontconfig made.
    Row {
        anchors.verticalCenter: parent.verticalCenter

        Glyph {
            anchors.baseline: rest.baseline
            text: script.text.slice(0, script.text.indexOf(" ") === -1 ? script.text.length : script.text.indexOf(" "))
            color: rest.color
        }

        Txt {
            id: rest
            text: script.text.indexOf(" ") === -1 ? "" : script.text.slice(script.text.indexOf(" "))
            color: script.cls.indexOf("doctor-fail") !== -1 ? Theme.tertiary : Theme.secondaryFixedDim
        }
    }
}
