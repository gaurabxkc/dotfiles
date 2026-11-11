import QtQuick
import Quickshell.Services.UPower
import "root:/Config"
import "root:/Services"
import "root:/Widgets"
import "root:/lib/Cockpit.js" as G
import "root:/lib/Fmt.js" as Fmt

// battery. Percent by default, time remaining on click, the detail on hover.
//
// The reading comes from sysfs, as waybar's did, refreshed whenever UPower
// reports a change and once a minute besides. UPower only supplies the events
// and the time estimates.
Pill {
    id: root

    padL: 14
    padR: 14

    readonly property var device: UPower.displayDevice
    readonly property int capacity: SysStat.batteryCapacity >= 0 ? SysStat.batteryCapacity : Math.round(device.percentage * 100)
    readonly property string status: SysStat.batteryStatus
    readonly property bool charging: status === "Charging"
    readonly property bool plugged: status === "Not charging" && capacity < 100
    readonly property bool critical: capacity <= 15 && !charging
    readonly property bool warning: capacity <= 30 && !charging

    property bool alt: false
    onClicked: button => {
        if (button === Qt.LeftButton)
            alt = !alt;
    }

    shown: device && device.isLaptopBattery

    Connections {
        target: root.device
        function onPercentageChanged() { SysStat.readBattery(); }
        function onStateChanged() { SysStat.readBattery(); }
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: SysStat.readBattery()
    }

    // waybar's "{H} h {M} min": both truncated, and nothing at all for 0 h 0 min.
    function span(seconds) {
        const h = Math.floor(seconds / 3600);
        const m = Math.floor((seconds - h * 3600) / 60);
        return h === 0 && m === 0 ? "" : h + " h " + m + " min";
    }

    readonly property real seconds: !device ? 0 : charging ? device.timeToFull : device.timeToEmpty

    Tip {
        item: root
        active: root.hovered
        x: root.pointerX
        y: root.pointerY
        text: {
            const left = root.span(root.seconds);
            const timeTo = left ? (root.charging ? "Full in " : "Empty in ") + left : root.plugged ? "Plugged" : root.status;
            return G.batteryTip.replace("{timeTo}", timeTo).replace("{power:0.1f}", SysStat.batteryWatts.toFixed(1)).replace("{health}", String(parseFloat((SysStat.batteryHealth * 100).toPrecision(3)))).replace("{cycles}", String(SysStat.batteryCycles));
        }
    }

    IconText {
        anchors.verticalCenter: parent.verticalCenter
        icon: root.charging ? G.batteryCharging : root.plugged ? G.batteryPlugged : Fmt.step(G.battery, root.capacity, 100)
        iconPt: root.charging ? Fonts.size + 2 : Fonts.size
        // format-charging and format-plugged win over format-alt; only the
        // plain format has an alternate.
        value: root.plugged ? "" : root.alt && !root.charging ? root.span(root.seconds) : root.capacity + "%"
        tint: root.critical ? Theme.error : root.warning ? Theme.warning : root.charging ? Theme.success : Theme.secondaryFixedDim
    }
}
