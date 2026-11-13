import QtQuick
import Quickshell
import Quickshell.Bluetooth
import "root:/Config"
import "root:/Services"
import "root:/Widgets"

// The Bluetooth page: what blueman's tray menu and manager window did.
//
// Paired devices first -- click to connect or disconnect, battery where the
// device reports it, Forget under the row -- then whatever a scan finds, which
// runs only while the page is open. Pairing a new device goes through
// device.pair(); BlueZ asks a pairing agent to confirm, and that is still
// blueman-applet, running without its tray icon.
Item {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter ? adapter.enabled : false
    readonly property var paired: Bluetooth.devices.values.filter(d => d.paired || d.bonded).sort((a, b) => (b.connected - a.connected) || String(a.name).localeCompare(String(b.name)))
    readonly property var found: Bluetooth.devices.values.filter(d => !d.paired && !d.bonded && d.name && d.name !== d.address)

    property var expanded: null

    Binding {
        target: root.adapter
        property: "discovering"
        value: Panel.open && Panel.page === "bluetooth" && root.on
        when: root.adapter !== null
    }

    function glyphFor(d) {
        const i = String(d.icon || "");
        return i.indexOf("headset") !== -1 || i.indexOf("headphone") !== -1 || i.indexOf("audio") !== -1 ? "\u{F02CB}" : i.indexOf("keyboard") !== -1 ? "\u{F030C}" : i.indexOf("mouse") !== -1 ? "\u{F037D}" : i.indexOf("phone") !== -1 ? "\u{F011C}" : i.indexOf("computer") !== -1 ? "\u{F0322}" : "\u{F00AF}";
    }

    function state(d) {
        switch (d.state) {
        case BluetoothDeviceState.Connecting:
            return "Connecting…";
        case BluetoothDeviceState.Disconnecting:
            return "Disconnecting…";
        case BluetoothDeviceState.Connected:
            return "Connected";
        default:
            return d.pairing ? "Pairing…" : "Not connected";
        }
    }

    Flickable {
        anchors.fill: parent
        contentHeight: list.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: list
            width: parent.width
            spacing: 2

            Txt {
                visible: !root.on
                x: 14
                text: root.adapter ? "Bluetooth is off" : "No Bluetooth adapter"
                px: Style.body
                color: Style.inkSoft
                topPadding: 12
            }

            Repeater {
                model: root.on ? root.paired : []

                PageRow {
                    id: row
                    required property var modelData
                    readonly property var d: modelData

                    glyph: root.glyphFor(d)
                    title: d.name || d.deviceName || d.address
                    active: d.connected
                    detail: root.state(d)
                    hint: d.batteryAvailable ? "\u{F0079} " + Math.round(d.battery * 100) + "%" : ""

                    onClicked: {
                        if (d.connected)
                            d.disconnect();
                        else
                            d.connect();
                    }

                    // Right-click opens Forget.
                    TapHandler {
                        acceptedButtons: Qt.RightButton
                        onTapped: root.expanded = root.expanded === row.d ? null : row.d
                    }

                    Row {
                        visible: root.expanded === row.d
                        spacing: 8
                        topPadding: 4
                        bottomPadding: 8
                        ActionButton {
                            text: "Forget"
                            danger: true
                            onClicked: {
                                row.d.forget();
                                root.expanded = null;
                            }
                        }
                    }
                }
            }

            Txt {
                visible: root.on
                x: 14
                text: root.found.length ? "Available" : "Searching for devices…"
                px: Style.small
                weight: Style.strong
                color: Style.inkDim
                topPadding: 10
                bottomPadding: 4
            }

            Repeater {
                model: root.on ? root.found : []

                PageRow {
                    required property var modelData
                    readonly property var d: modelData
                    glyph: root.glyphFor(d)
                    title: d.name
                    detail: d.pairing ? "Pairing…" : ""
                    hint: "Pair"
                    dim: true
                    onClicked: d.pair()
                }
            }

            PageRow {
                glyph: "\u{F0493}"
                title: "Send files, adapters…"
                detail: "The full Bluetooth manager"
                dim: true
                onClicked: {
                    Panel.open = false;
                    Quickshell.execDetached(["blueman-manager"]);
                }
            }
        }
    }
}
