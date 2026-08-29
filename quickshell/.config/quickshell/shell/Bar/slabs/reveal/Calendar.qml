import QtQuick
import Quickshell
import Quickshell.Io
import "root:/Config"

// The month, drawn rather than typeset.
//
// The capsule clock rendered this into a tooltip as <tt> rich text with today
// bracketed, because a tooltip is a string and a string was all waybar could
// carry. Here it is a grid, so today is a filled cell and the weekend column is
// a colour rather than a convention you have to know about.
Column {
    id: root

    spacing: 10

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    readonly property date now: clock.date
    readonly property int today: now.getDate()
    readonly property int month: now.getMonth()
    readonly property int year: now.getFullYear()

    // Monday-first, matching the locale the rest of this desktop uses.
    readonly property int lead: (new Date(year, month, 1).getDay() + 6) % 7
    readonly property int days: new Date(year, month + 1, 0).getDate()

    readonly property var cells: {
        const out = [];
        for (let i = 0; i < lead; i++)
            out.push(0);
        for (let d = 1; d <= days; d++)
            out.push(d);
        return out;
    }

    Text {
        text: Qt.formatDate(root.now, "dddd d MMMM yyyy")
        color: Theme.onSurface
        font.family: Fonts.ui
        font.pointSize: Fonts.size
        font.weight: Fonts.weight
    }

    Grid {
        columns: 7
        spacing: 2

        Repeater {
            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

            Text {
                required property var modelData
                required property int index

                width: 26
                height: 18
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: modelData
                color: index >= 5 ? Theme.tertiary : Theme.onSurfaceVariant
                font.family: Fonts.ui
                font.pointSize: Fonts.sizeSmall
            }
        }

        Repeater {
            model: root.cells

            Rectangle {
                required property var modelData
                readonly property bool isToday: modelData === root.today

                width: 26
                height: 22
                radius: 7
                color: isToday ? Theme.primary : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: parent.modelData > 0 ? parent.modelData : ""
                    color: parent.isToday ? Theme.onPrimary : Theme.onSurfaceVariant
                    font.family: Fonts.mono
                    font.pointSize: Fonts.sizeSmall
                }
            }
        }
    }

    Text {
        text: uptime.value
        color: Theme.onSurfaceVariant
        font.family: Fonts.ui
        font.pointSize: Fonts.sizeSmall
    }

    // /proc/uptime is two floats, the first being seconds since boot. Read on a
    // minute, because that is the precision anyone reads it at.
    QtObject {
        id: uptime

        property string value: ""

        function refresh() {
            uptimeFile.reload();
            const secs = parseFloat(String(uptimeFile.text()).trim().split(/\s+/)[0]);
            if (isNaN(secs))
                return;
            const d = Math.floor(secs / 86400);
            const h = Math.floor((secs % 86400) / 3600);
            const m = Math.floor((secs % 3600) / 60);
            value = "Up " + (d > 0 ? d + "d " + h + "h" : h > 0 ? h + "h " + m + "m" : m + "m");
        }
    }

    FileView {
        id: uptimeFile
        path: "/proc/uptime"
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: uptime.refresh()
    }
}
