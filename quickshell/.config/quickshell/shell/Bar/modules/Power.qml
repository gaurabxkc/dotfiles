import QtQuick
import "root:/Config"
import "root:/Services"
import "root:/Widgets"
import "root:/lib/Icons.js" as Icons

// Opens the power menu -- the QML one, so the bar has no dependency on rofi
// still being installed.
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
        onTapped: Launcher.power()
    }
}
