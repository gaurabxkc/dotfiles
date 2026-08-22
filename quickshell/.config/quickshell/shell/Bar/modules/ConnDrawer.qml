import QtQuick
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Io
import "root:/Config"
import "root:/Services"
import "root:/Widgets"
import "root:/lib/Icons.js" as Icons
import "root:/lib/Fmt.js" as Fmt

// Network, opening onto bluetooth.
//
// Both are native now. nm-applet and blueman-applet only ever existed to put
// these two icons in the tray, so once this module is live they come out of
// autostart -- two fewer processes and two fewer tray items.
Drawer {
    id: root

    duration: 500
    handleLeftMargin: 4
    handleRightMargin: 10

    // Identified by capability rather than by a type enum: only a WifiDevice
    // carries a `networks` model, and that holds regardless of what the enum
    // happens to be called.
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

    // waybar opened nm-applet here. That applet is gone, so the click opens
    // the network picker instead -- the same list, without the extra process.
    pinOnTap: false
    onHandleTapped: Launcher.wifi()

    Tip {
        item: root
        active: root.hovered
        text: {
            if (!Networking.wifiEnabled)
                return "Wi-Fi is off";
            if (!root.activeNetwork)
                return "No connection";
            return root.activeNetwork.name + "<br>Signal " + Math.round(root.activeNetwork.signalStrength * 100) + "%";
        }
    }

    // Scroll toggles the radio, as on-scroll-up/down did with nmcli.
    WheelHandler {
        onWheel: event => Networking.wifiEnabled = event.angleDelta.y > 0
    }

    Process {
        id: blueman
        command: ["blueman-manager"]
    }

    handle: Icon {
        text: !Networking.wifiEnabled ? Icons.netDisabled : root.activeNetwork ? Fmt.ramp(Icons.wifi, root.activeNetwork.signalStrength) : Icons.netDisconnected
        color: root.activeNetwork ? Theme.secondaryFixedDim : Theme.outlineVariant
    }

    content: Icon {
        id: btIcon

        text: !root.adapter || !root.adapter.enabled ? Icons.bluetoothDisabled : root.btConnected ? Icons.bluetoothConnected : Icons.bluetooth
        color: root.btConnected ? Theme.primary : !root.adapter || !root.adapter.enabled ? Theme.outlineVariant : Theme.secondaryFixedDim

        // Left opens the manager, right toggles the radio -- the split waybar
        // used, so the muscle memory carries over.
        Tip {
            item: btIcon
            active: btHover.hovered
            text: {
                if (!root.adapter)
                    return "No bluetooth adapter";
                if (!root.adapter.enabled)
                    return "Bluetooth is off";
                const connected = Bluetooth.devices.values.filter(d => d.connected);
                if (!connected.length)
                    return root.adapter.name + "<br>No devices connected";
                const lines = [connected.length + " connected"];
                for (const d of connected)
                    lines.push((d.name || d.address) + (d.batteryAvailable ? "  " + Math.round(d.battery * 100) + "%" : ""));
                return lines.join("<br>");
            }
        }

        HoverHandler {
            id: btHover
        }

        TapHandler {
            acceptedButtons: Qt.LeftButton
            onTapped: blueman.running = true
        }

        TapHandler {
            acceptedButtons: Qt.RightButton
            onTapped: if (root.adapter)
                root.adapter.enabled = !root.adapter.enabled
        }
    }
}
