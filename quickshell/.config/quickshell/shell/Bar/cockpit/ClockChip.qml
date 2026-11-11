import QtQuick
import Quickshell
import "root:/Config"
import "root:/Widgets"
import "root:/lib/Cockpit.js" as G

// clock: HH.MM, the date on click, the month on hover.
Pill {
    id: root

    padL: 14
    padR: 9

    property bool alt: false
    onClicked: button => {
        if (button === Qt.LeftButton)
            alt = !alt;
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    function calendar(d) {
        const loc = Qt.locale();
        const first = loc.firstDayOfWeek % 7;          // 0 = Sunday
        const y = d.getFullYear(), m = d.getMonth();
        // Flush left, not centred over the grid: that is how waybar prints it.
        const lines = [loc.standaloneMonthName(m, Locale.LongFormat) + " " + y];
        const names = [];
        for (let i = 0; i < 7; i++)
            names.push(loc.dayName((first + i) % 7, Locale.ShortFormat).slice(0, 2));
        lines.push(names.join(" "));
        const lead = (new Date(y, m, 1).getDay() - first + 7) % 7;
        const days = new Date(y, m + 1, 0).getDate();
        let row = "   ".repeat(lead);
        for (let day = 1; day <= days; day++) {
            row += String(day).padStart(2, " ");
            if ((lead + day) % 7 === 0) {
                lines.push(row);
                row = "";
            } else {
                row += " ";
            }
        }
        if (row.trim())
            lines.push(row.replace(/\s+$/, ""));
        return lines.join("\n");
    }

    Tip {
        item: root
        active: root.hovered
        x: root.pointerX
        y: root.pointerY
        mono: true
        text: root.calendar(clock.date)
    }

    IconText {
        anchors.verticalCenter: parent.verticalCenter
        icon: G.clock
        // The trailing space is in the waybar format string, inside the span.
        value: root.alt ? Qt.formatDateTime(clock.date, "dd MMMM yyyy") : Qt.formatDateTime(clock.date, "HH.mm") + " "
    }
}
