import QtQuick
import Quickshell
import "root:/Config"
import "root:/Widgets"
import "root:/lib/Icons.js" as Icons
import "root:/lib/Fmt.js" as Fmt

// The clock always shows its value -- it is the one module whose number is the
// point -- and the click toggles to the date, as format-alt did.
Capsule {
    id: root

    spacing: 6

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

    // The calendar waybar rendered as <tt><small>{calendar}</small></tt>.
    // Checking a date without opening anything is most of what it was for.
    Tip {
        item: root
        active: root.hovered
        text: "<b>" + Qt.formatDate(clock.date, "MMMM yyyy") + "</b><br><br><tt>" + Fmt.calendar(clock.date) + "</tt>"
    }
}
