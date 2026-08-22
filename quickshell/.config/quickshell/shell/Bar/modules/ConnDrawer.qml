import QtQuick
import Quickshell.Networking
import Quickshell.Bluetooth
import "root:/Config"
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

    handle: Icon {
        text: !Networking.wifiEnabled ? Icons.netDisabled : root.activeNetwork ? Fmt.ramp(Icons.wifi, root.activeNetwork.signalStrength) : Icons.netDisconnected
        color: root.activeNetwork ? Theme.secondaryFixedDim : Theme.outlineVariant
    }

    content: Icon {
        text: !root.adapter || !root.adapter.enabled ? Icons.bluetoothDisabled : root.btConnected ? Icons.bluetoothConnected : Icons.bluetooth
        color: root.btConnected ? Theme.primary : !root.adapter || !root.adapter.enabled ? Theme.outlineVariant : Theme.secondaryFixedDim

        TapHandler {
            onTapped: if (root.adapter)
                root.adapter.enabled = !root.adapter.enabled
        }
    }
}
