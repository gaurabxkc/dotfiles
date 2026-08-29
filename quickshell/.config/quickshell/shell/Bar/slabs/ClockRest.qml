import QtQuick
import Quickshell
import "root:/Config"
import "root:/Widgets"

// Day and time, and nothing else at rest.
//
// No glyph. The capsule bar prefixed a clock icon because a lone pair of digits
// in a row of icon-led pills read as unlabelled; a slab of its own does not
// need telling apart from anything. The date lives in the reveal, which is why
// the format-alt click the capsule clock carried is gone -- there is nothing
// left for it to toggle to.
Item {
    id: root

    implicitWidth: label.implicitWidth
    implicitHeight: label.implicitHeight

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    readonly property date now: clock.date

    Text {
        id: label
        anchors.centerIn: parent
        text: Qt.formatDateTime(clock.date, "ddd HH:mm")
        color: Theme.onSurface
        font.family: Fonts.ui
        font.pointSize: Fonts.size + 1
        font.weight: Fonts.weight
    }
}
