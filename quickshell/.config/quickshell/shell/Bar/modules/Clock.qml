import QtQuick
import Quickshell
import "root:/Config"
import "root:/Widgets"
import "root:/lib/Icons.js" as Icons

// The clock always shows its value -- it is the one module whose number is the
// point -- and the click toggles to the date, as format-alt did.
Capsule {
    id: root

    property bool showDate: false

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        text: Icons.clock
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.showDate ? Qt.formatDate(clock.date, "d MMMM yyyy") : Qt.formatDateTime(clock.date, "HH.mm")
        color: Theme.secondaryFixedDim
        font.family: Fonts.ui
        font.pointSize: Fonts.size + 1
        font.weight: Fonts.weight
    }

    TapHandler {
        onTapped: root.showDate = !root.showDate
    }
}
