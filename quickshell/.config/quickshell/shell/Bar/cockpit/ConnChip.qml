import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import "root:/Config"
import "root:/Services"
import "root:/Widgets"
import "root:/lib/Cockpit.js" as G
import "root:/lib/Fmt.js" as Fmt

// group/connections: network on the face, bluetooth behind it.
Pill {
    id: root

    readonly property var wifi: Networking.devices.values.find(d => d.scannerEnabled !== undefined) || null
    readonly property var wired: Networking.devices.values.find(d => d.hasLink !== undefined) || null
    readonly property var network: wifi ? wifi.networks.values.find(n => n.connected) || null : null
    readonly property int signal: network ? Math.round(network.signalStrength * 100) : 0

    // waybar's states, in the order it resolved them.
    readonly property string state: wired && wired.connected && wired.hasLink ? "ethernet" : network ? "wifi" : !Networking.wifiEnabled ? "disabled" : "disconnected"

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var paired: Bluetooth.devices.values.filter(d => d.connected)

    property string frequency: ""

    Process {
        id: freq
        command: ["sh", "-c", "nmcli -t -f IN-USE,FREQ device wifi list --rescan no | sed -n 's/^\\*:\\([0-9]*\\).*/\\1/p' | head -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const mhz = parseInt(text, 10);
                root.frequency = isNaN(mhz) ? "" : (mhz / 1000).toFixed(1);
            }
        }
    }

    function rate(bytes) {
        const units = ["", "k", "M", "G"];
        let f = bytes, p = 0;
        while (p + 1 < units.length && f / 1000 >= 1) {
            f /= 1000;
            p++;
        }
        return f.toFixed(1) + units[p] + "B/s";
    }

    Reveal {
        open: root.hovered
        duration: 500

        // #bluetooth: padding 0 8px, margin-right 2px.
        Item {
            id: bt

            readonly property bool off: !root.adapter || !root.adapter.enabled

            height: parent.height
            implicitWidth: btGlyph.implicitWidth + 18

            Glyph {
                id: btGlyph
                x: 8
                anchors.verticalCenter: parent.verticalCenter
                text: bt.off ? G.btDisabled : root.paired.length ? G.btConnected : G.bt
            }

            HoverHandler {
                id: btHover
            }

            Tip {
                item: bt
                active: btHover.hovered
                x: root.pointerX
                y: root.pointerY
                text: {
                    if (!root.adapter)
                        return "No controller";
                    if (!root.paired.length)
                        return G.btTip.replace("{controller_alias}", root.adapter.name).replace("{status}", root.adapter.enabled ? "on" : "off");
                    const lines = root.paired.map(d => (d.batteryAvailable ? G.btTipDeviceBattery : G.btTipDevice).replace("{device_alias}", d.name || d.address).replace("{device_battery_percentage}", String(Math.round(d.battery * 100))));
                    return G.btTipConnected.replace("{num_connections}", String(root.paired.length)).replace("{device_enumerate}", lines.join("\n"));
                }
            }

            TapHandler {
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                // Left: the panel's Bluetooth page. Right: the radio on or off.
                onTapped: (point, button) => {
                    if (button === Qt.RightButton)
                        Quickshell.execDetached(["rfkill", "toggle", "bluetooth"]);
                    else
                        Panel.show("bluetooth");
                }
            }
        }

        // #network: padding 0 10px 0 4px.
        handle: Item {
            id: net

            height: parent.height
            implicitWidth: netGlyph.implicitWidth + 14

            Glyph {
                id: netGlyph
                x: 4
                anchors.verticalCenter: parent.verticalCenter
                text: root.state === "wifi" ? Fmt.step(G.wifi, root.signal, 100) : root.state === "ethernet" ? G.netEthernet : root.state === "disabled" ? G.netDisabled : G.netDisconnected
                color: root.state === "disabled" ? Theme.error : Theme.secondaryFixedDim
            }

            // The rate sampler runs only while this tooltip can be shown.
            Binding {
                target: Net
                property: "demand"
                value: netHover.hovered
            }

            HoverHandler {
                id: netHover
                onHoveredChanged: if (hovered && root.state === "wifi")
                    freq.running = true
            }

            Tip {
                item: net
                active: netHover.hovered
                x: root.pointerX
                y: root.pointerY
                text: {
                    const fill = s => s.replace("{essid}", root.network ? root.network.name : "").replace("{signalStrength}", String(root.signal)).replace("{frequency}", root.frequency).replace("{ifname}", root.wired ? root.wired.name : "").replace("{bandwidthDownBytes}", root.rate(Net.downRate)).replace("{bandwidthUpBytes}", root.rate(Net.upRate));
                    return fill(root.state === "wifi" ? G.netTipWifi : root.state === "ethernet" ? G.netTipEthernet : root.state === "disabled" ? G.netTipDisabled : G.netTipDisconnected);
                }
            }

            TapHandler {
                onTapped: Panel.show("wifi")
            }

            WheelHandler {
                onWheel: event => Quickshell.execDetached(["nmcli", "radio", "wifi", event.angleDelta.y > 0 ? "on" : "off"])
            }
        }
    }
}
