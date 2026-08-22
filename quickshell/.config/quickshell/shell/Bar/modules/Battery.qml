import QtQuick
import Quickshell.Services.UPower
import "root:/Config"
import "root:/Widgets"
import "root:/lib/Icons.js" as Icons
import "root:/lib/Fmt.js" as Fmt

// Event-driven, unlike the 60s poll waybar ran. UPower pushes changes, so the
// reading is right the instant the cable moves rather than up to a minute later.
Capsule {
    id: root

    readonly property var device: UPower.displayDevice
    readonly property real fraction: device ? device.percentage : 0
    readonly property bool charging: device ? device.state === UPowerDeviceState.Charging : false
    readonly property bool full: device ? device.state === UPowerDeviceState.FullyCharged : false
    readonly property bool warning: fraction <= 0.30 && !charging
    readonly property bool critical: fraction <= 0.15 && !charging

    visible: device && device.isLaptopBattery

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        text: root.charging ? Icons.batteryCharging : root.full ? Icons.batteryPlugged : Fmt.ramp(Icons.battery, root.fraction)
        color: root.critical ? Theme.error : root.warning ? Theme.warning : root.charging ? Theme.success : Theme.secondaryFixedDim
        scale: root.charging ? 1.1 : 1.0
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Fmt.percent(root.fraction)
        color: root.critical ? Theme.error : root.warning ? Theme.warning : Theme.secondaryFixedDim
        font.family: Fonts.ui
        font.pointSize: Fonts.size + 1
        font.weight: Fonts.weight
    }
}
