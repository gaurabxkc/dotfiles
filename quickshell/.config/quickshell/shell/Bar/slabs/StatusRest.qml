import QtQuick
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import Quickshell.Hyprland
import "root:/Config"
import "root:/Services"
import "root:/Widgets"
import "root:/lib/Icons.js" as Icons
import "root:/lib/Fmt.js" as Fmt

// The status cluster: what is on, and how much is left.
//
// Four indicators and a number, and none of them carry a value at rest -- the
// volume percentage, the network name, the bluetooth device and the battery's
// time remaining are all one hover away in this slab's own reveal. The battery
// keeps its digits because a battery icon without them is a shape you have to
// interpret, and it is the one reading people actually want a number for.
Row {
    id: root

    spacing: 10

    readonly property var wifiDevice: {
        const d = Networking.devices.values.filter(x => x.networks !== undefined);
        return d.length ? d[0] : null;
    }

    readonly property var activeNetwork: {
        if (!wifiDevice)
            return null;
        const n = wifiDevice.networks.values.filter(x => x.connected);
        return n.length ? n[0] : null;
    }

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool btConnected: Bluetooth.devices.values.some(d => d.connected)

    readonly property var device: UPower.displayDevice
    readonly property real fraction: device ? device.percentage : 0
    readonly property bool charging: device ? device.state === UPowerDeviceState.Charging : false
    readonly property bool full: device ? device.state === UPowerDeviceState.FullyCharged : false
    readonly property bool batteryWarning: fraction <= 0.30 && !charging
    readonly property bool batteryCritical: fraction <= 0.20 && !charging

    // The escape hatch on progressive disclosure.
    //
    // Hiding a reading until it is asked for is fine right up until the reading
    // is the one that needed saying without being asked. A hidden critical
    // temperature is not minimalism, it is a missing alarm -- so the conditions
    // that matter promote a dot onto the rest row, and the reason for it is in
    // the reveal a hover away.
    readonly property bool urgentWorkspace: Hyprland.workspaces.values.some(w => w.urgent)
    readonly property bool alert: SysStat.temperatureCritical || SysStat.diskCritical || urgentWorkspace

    HoverHandler {
        id: rowHover
    }

    Tip {
        item: root
        active: rowHover.hovered && !root.alert
        text: "Hover for detail<br>Click for the control centre"
    }

    // Opens the real control centre. The reveal below is a readout, not a
    // second one of these -- see reveal/SystemDetail.qml.
    TapHandler {
        acceptedButtons: Qt.LeftButton
        onTapped: Panel.toggle()
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.alert
        implicitWidth: 6
        implicitHeight: 6
        radius: 3
        color: Theme.error

        SequentialAnimation on opacity {
            running: root.alert
            loops: Animation.Infinite

            NumberAnimation {
                to: 0.35
                duration: 900
                easing.type: Easing.InOutSine
            }

            NumberAnimation {
                to: 1.0
                duration: 900
                easing.type: Easing.InOutSine
            }
        }

        HoverHandler {
            id: alertHover
        }

        Tip {
            item: root
            active: alertHover.hovered
            text: {
                const why = [];
                if (SysStat.temperatureCritical)
                    why.push("CPU " + SysStat.temperature + "&deg;C");
                if (SysStat.diskCritical)
                    why.push("Disk " + Fmt.percent(SysStat.disk) + " full");
                if (root.urgentWorkspace)
                    why.push("A window wants attention");
                return why.join("<br>");
            }
        }
    }

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        text: Audio.muted ? Icons.volumeMuted : Audio.headphones ? Icons.headphones : Fmt.ramp(Icons.volume, Audio.volume)
        color: Audio.muted ? Theme.outlineVariant : Theme.secondaryFixedDim

        TapHandler {
            acceptedButtons: Qt.RightButton
            onTapped: Audio.toggleMute()
        }
    }

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        text: !Networking.wifiEnabled ? Icons.netDisabled : root.activeNetwork ? Fmt.ramp(Icons.wifi, root.activeNetwork.signalStrength) : Icons.netDisconnected
        color: root.activeNetwork ? Theme.secondaryFixedDim : Theme.outlineVariant

        // Scroll toggles the radio, as it did on the capsule bar's network icon.
        WheelHandler {
            onWheel: event => Networking.wifiEnabled = event.angleDelta.y > 0
        }
    }

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        // Bluetooth is the one indicator that hides when it has nothing to say:
        // an adapter that is off and has no devices is not a state worth a slot.
        visible: root.adapter && (root.adapter.enabled || root.btConnected)
        text: root.btConnected ? Icons.bluetoothConnected : Icons.bluetooth
        color: root.btConnected ? Theme.primary : Theme.secondaryFixedDim

        TapHandler {
            acceptedButtons: Qt.RightButton
            onTapped: if (root.adapter)
                root.adapter.enabled = !root.adapter.enabled
        }
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        visible: root.device && root.device.isLaptopBattery

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            text: root.charging ? Icons.batteryCharging : root.full ? Icons.batteryPlugged : Fmt.ramp(Icons.battery, root.fraction)
            color: root.batteryCritical ? Theme.error : root.batteryWarning ? Theme.warning : root.charging ? Theme.success : Theme.secondaryFixedDim
            scale: 0.95
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Fmt.percent(root.fraction)
            color: root.batteryCritical ? Theme.error : root.batteryWarning ? Theme.warning : Theme.onSurface
            font.family: Fonts.ui
            font.pointSize: Fonts.size
            font.weight: Fonts.weight
        }
    }
}
