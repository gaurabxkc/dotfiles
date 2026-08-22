import QtQuick
import Quickshell.Services.UPower
import "root:/Config"
import "root:/Widgets"
import "root:/lib/Icons.js" as Icons
import "root:/Services"
import "root:/lib/Fmt.js" as Fmt

// Event-driven, unlike the 60s poll waybar ran. UPower pushes changes, so the
// reading is right the instant the cable moves rather than up to a minute later.
Capsule {
    id: root

    spacing: 6

    readonly property var device: UPower.displayDevice
    readonly property real fraction: device ? device.percentage : 0
    readonly property bool charging: device ? device.state === UPowerDeviceState.Charging : false
    readonly property bool full: device ? device.state === UPowerDeviceState.FullyCharged : false
    readonly property bool warning: fraction <= 0.30 && !charging
    readonly property bool critical: fraction <= 0.15 && !charging

    visible: device && device.isLaptopBattery

    // The tooltip waybar had, and the reason it mattered: this is where a
    // degrading cell shows up. Condition and cycles come from sysfs because
    // UPower reports healthSupported = false on this battery.
    Tip {
        item: root
        active: root.hovered
        text: {
            if (!root.device)
                return "";
            const lines = [];
            const secs = root.charging ? root.device.timeToFull : root.device.timeToEmpty;
            const d = Fmt.duration(secs);
            if (d)
                lines.push(d + (root.charging ? " until full" : " remaining"));
            else
                lines.push(root.full ? "Fully charged" : "Estimating");
            lines.push("");
            lines.push("Draw&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;" + root.device.changeRate.toFixed(1) + " W");
            if (SysStat.batteryHealth > 0)
                lines.push("Condition " + Math.round(SysStat.batteryHealth * 100) + "%");
            if (SysStat.batteryCycles > 0)
                lines.push("Cycles&nbsp;&nbsp;&nbsp;" + SysStat.batteryCycles);
            return lines.join("<br>");
        }
    }

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        text: root.charging ? Icons.batteryCharging : root.full ? Icons.batteryPlugged : Fmt.ramp(Icons.battery, root.fraction)
        color: root.critical ? Theme.error : root.warning ? Theme.warning : root.charging ? Theme.success : Theme.secondaryFixedDim
        scale: root.charging ? 1.1 : 1.0
    }

    // format-alt: waybar toggled the label to time-remaining on click.
    property bool showTime: false

    TapHandler {
        onTapped: root.showTime = !root.showTime
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: {
            if (!root.showTime)
                return Fmt.percent(root.fraction);
            const secs = root.charging ? root.device.timeToFull : root.device.timeToEmpty;
            return Fmt.duration(secs) || Fmt.percent(root.fraction);
        }
        color: root.critical ? Theme.error : root.warning ? Theme.warning : Theme.secondaryFixedDim
        font.family: Fonts.ui
        font.pointSize: Fonts.size + 1
        font.weight: Fonts.weight
    }
}
