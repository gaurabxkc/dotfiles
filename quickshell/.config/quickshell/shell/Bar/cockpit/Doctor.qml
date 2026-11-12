import QtQuick
import Quickshell
import "root:/Config"
import "root:/Services"
import "root:/Widgets"

// custom/doctor: shows only when desk-doctor found drift.
//
// Same chip as every other module (Config/Style.qml).
Pill {
    id: root

    shown: script.text !== ""
    padL: 9
    padR: 9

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
