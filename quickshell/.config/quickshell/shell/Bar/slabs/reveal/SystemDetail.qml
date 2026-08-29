import QtQuick
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import "root:/Config"
import "root:/Services"
import "root:/Widgets"
import "root:/lib/Icons.js" as Icons
import "root:/lib/Fmt.js" as Fmt

// Everything the status cluster is not saying at rest.
//
// Readouts and two controls, deliberately NOT a second control centre. The
// shell already has Panel/ControlCenter.qml, which is where toggles, per-app
// volume and the device pickers live, and a click on the status cluster opens
// it. This is the glance you take without committing to opening anything --
// which is exactly the pair of jobs the capsule bar collapsed into four
// separate hover drawers.
Column {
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

    readonly property var battery: UPower.displayDevice
    readonly property bool charging: battery ? battery.state === UPowerDeviceState.Charging : false

    readonly property int panelWidth: 230

    // --- the two controls ----------------------------------------------------

    Row {
        spacing: 10

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            text: Audio.muted ? Icons.volumeMuted : Fmt.ramp(Icons.volume, Audio.volume)
            color: Audio.muted ? Theme.outlineVariant : Theme.secondaryFixedDim
            scale: 0.9

            TapHandler {
                onTapped: Audio.toggleMute()
            }
        }

        Slider {
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: root.panelWidth - 66
            value: Audio.volume
            tint: Audio.muted ? Theme.outlineVariant : Theme.primary
            onMoved: v => Audio.setVolume(v)
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: 32
            horizontalAlignment: Text.AlignRight
            text: Fmt.percent(Audio.volume)
            color: Theme.onSurfaceVariant
            font.family: Fonts.mono
            font.pointSize: Fonts.sizeSmall
        }
    }

    Row {
        spacing: 10

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            text: Fmt.ramp(Icons.brightness, Brightness.value)
            scale: 0.9
        }

        Slider {
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: root.panelWidth - 66
            value: Brightness.value
            minimum: Brightness.minimum
            onMoved: v => Brightness.setValue(v)
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: 32
            horizontalAlignment: Text.AlignRight
            text: Fmt.percent(Brightness.value)
            color: Theme.onSurfaceVariant
            font.family: Fonts.mono
            font.pointSize: Fonts.sizeSmall
        }
    }

    // --- the link ------------------------------------------------------------

    Row {
        spacing: 10
        visible: root.activeNetwork !== null || Networking.wifiEnabled

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
                text: root.activeNetwork ? root.activeNetwork.name : "Not connected"
                color: root.activeNetwork ? Theme.onSurface : Theme.onSurfaceVariant
                font.family: Fonts.ui
                font.pointSize: Fonts.sizeSmall
                font.weight: Fonts.weight
            }

            Row {
                spacing: 8

                Text {
                    text: Icons.netDown + " " + Net.downText
                    color: Theme.onSurfaceVariant
                    font.family: Fonts.mono
                    font.pointSize: Fonts.sizeSmall - 1
                }

                Text {
                    text: Icons.netUp + " " + Net.upText
                    color: Theme.onSurfaceVariant
                    font.family: Fonts.mono
                    font.pointSize: Fonts.sizeSmall - 1
                }
            }
        }

        Sparkline {
            id: netGraph

            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: 62
            implicitHeight: 20
            tint: Theme.primary
            // Below ~4 KB/s is a link doing nothing. Scaling to the true peak
            // there turns idle chatter into a mountain range.
            floorPeak: 4096

            Connections {
                target: Net
                function onSampled(down, up) {
                    netGraph.push(down);
                }
            }
        }
    }

    // --- the machine ---------------------------------------------------------

    Meter {
        implicitWidth: root.panelWidth
        label: "CPU"
        value: Fmt.percent(SysStat.cpu)
        fraction: SysStat.cpu
        tint: SysStat.cpuCritical ? Theme.error : SysStat.cpuWarning ? Theme.warning : Theme.secondaryFixedDim
    }

    Meter {
        implicitWidth: root.panelWidth
        label: "Memory"
        value: SysStat.memoryText
        fraction: SysStat.memory
        tint: SysStat.memoryCritical ? Theme.error : SysStat.memoryWarning ? Theme.warning : Theme.secondaryFixedDim
    }

    Meter {
        implicitWidth: root.panelWidth
        label: "Disk"
        value: Fmt.percent(SysStat.disk)
        fraction: SysStat.disk
        tint: SysStat.diskCritical ? Theme.error : SysStat.diskWarning ? Theme.warning : Theme.secondaryFixedDim
    }

    Meter {
        implicitWidth: root.panelWidth
        label: "Temperature"
        value: SysStat.temperature + "°C"
        // No absolute ceiling exists for a package sensor, so the bar is scaled
        // against the point the shell already calls critical: full means 80.
        fraction: SysStat.temperature / 80
        tint: SysStat.temperatureCritical ? Theme.error : Theme.secondaryFixedDim
    }

    // --- the battery ---------------------------------------------------------

    Row {
        spacing: 8
        visible: root.battery && root.battery.isLaptopBattery

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: {
                if (!root.battery)
                    return "";
                const secs = root.charging ? root.battery.timeToFull : root.battery.timeToEmpty;
                const d = Fmt.duration(secs);
                if (d)
                    return d + (root.charging ? " until full" : " remaining");
                return root.battery.state === UPowerDeviceState.FullyCharged ? "Fully charged" : "Estimating";
            }
            color: Theme.onSurface
            font.family: Fonts.ui
            font.pointSize: Fonts.sizeSmall
            font.weight: Fonts.weight
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            // Condition and cycles come from sysfs rather than UPower, which
            // reports healthSupported = false on this battery.
            text: {
                const bits = [];
                if (root.battery && root.battery.changeRate > 0)
                    bits.push(root.battery.changeRate.toFixed(1) + "W");
                if (SysStat.batteryHealth > 0)
                    bits.push(Math.round(SysStat.batteryHealth * 100) + "% health");
                return bits.join("  ");
            }
            color: Theme.onSurfaceVariant
            font.family: Fonts.mono
            font.pointSize: Fonts.sizeSmall - 1
        }
    }

    // --- out -----------------------------------------------------------------

    Row {
        spacing: 14

        Icon {
            text: Icons.power
            color: powerHover.hovered ? Theme.error : Theme.secondaryFixedDim
            scale: 0.95

            Behavior on color {
                ColorAnimation {
                    duration: 150
                }
            }

            HoverHandler {
                id: powerHover
            }

            TapHandler {
                onTapped: Launcher.power()
            }
        }

        Icon {
            text: Icons.bluetooth
            color: btHover.hovered ? Theme.primary : Theme.secondaryFixedDim
            scale: 0.95

            HoverHandler {
                id: btHover
            }

            TapHandler {
                onTapped: Launcher.bluetooth()
            }
        }

        Icon {
            text: Icons.netLinked
            color: wifiHover.hovered ? Theme.primary : Theme.secondaryFixedDim
            scale: 0.95

            HoverHandler {
                id: wifiHover
            }

            TapHandler {
                onTapped: Launcher.wifi()
            }
        }
    }
}
