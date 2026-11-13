import QtQuick
import Quickshell
import Quickshell.Networking
import "root:/Config"
import "root:/Services"
import "root:/Widgets"

// The Wi-Fi page: what nm-applet's menu and desk-wifi did, in the panel.
//
// Networks are listed connected first, then saved, then by signal. A click
// on a saved or open network connects; on a secured new one it opens a
// password field under the row. The connected one opens Disconnect and
// Forget. NetworkManager keeps the passwords (system-owned, as all saved
// networks here already are), so nothing needs nm-applet as an agent.
Item {
    id: root

    readonly property var dev: Networking.devices.values.find(d => d.type === DeviceType.Wifi) || null
    readonly property var networks: {
        if (!dev)
            return [];
        const seen = {};
        const list = [];
        for (const n of dev.networks.values) {
            // One row per name: the strongest access point stands for it.
            if (!n.name)
                continue;
            if (seen[n.name] && seen[n.name].signalStrength >= n.signalStrength && !n.connected)
                continue;
            seen[n.name] = n;
        }
        for (const k in seen)
            list.push(seen[k]);
        list.sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength));
        return list;
    }

    property var expanded: null
    property string failed: ""
    property var failedFor: null

    // Scanning only while the page is on screen.
    Binding {
        target: root.dev
        property: "scannerEnabled"
        value: Panel.open && Panel.page === "wifi"
        when: root.dev !== null
    }

    function glyphFor(n) {
        const s = n.signalStrength;
        return s > 0.8 ? "\u{F0928}" : s > 0.6 ? "\u{F0925}" : s > 0.4 ? "\u{F0922}" : s > 0.2 ? "\u{F091F}" : "\u{F092F}";
    }

    function secured(n) {
        return n.security !== WifiSecurityType.Open && n.security !== WifiSecurityType.Unknown;
    }

    function reason(r) {
        switch (r) {
        case ConnectionFailReason.NoSecrets:
            return "Wrong or missing password";
        case ConnectionFailReason.WifiAuthTimeout:
            return "Timed out authenticating";
        case ConnectionFailReason.WifiNetworkLost:
            return "Network went out of range";
        default:
            return "Could not connect";
        }
    }

    Instantiator {
        model: root.networks
        Connections {
            required property var modelData
            target: modelData
            function onConnectionFailed(r) {
                root.failed = root.reason(r);
                root.failedFor = modelData;
                if (r === ConnectionFailReason.NoSecrets)
                    root.expanded = modelData;
            }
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
                visible: !Networking.wifiEnabled
                x: 14
                text: "Wi-Fi is off"
                px: Style.body
                color: Style.inkSoft
                topPadding: 12
            }

            Txt {
                visible: Networking.wifiEnabled && root.networks.length === 0
                x: 14
                text: "Looking for networks…"
                px: Style.body
                color: Style.inkSoft
                topPadding: 12
            }

            Repeater {
                model: Networking.wifiEnabled ? root.networks : []

                PageRow {
                    id: row

                    required property var modelData
                    readonly property var n: modelData
                    readonly property bool open_: root.expanded === n
                    readonly property bool busy: n.stateChanging || n.state === ConnectionState.Connecting

                    glyph: root.glyphFor(n)
                    title: n.name
                    active: n.connected
                    detail: busy ? "Connecting…" : root.failedFor === n && root.failed ? root.failed : n.connected ? "Connected" : n.known ? "Saved" : ""
                    hint: (root.secured(n) ? "\u{F033E}  " : "") + Math.round(n.signalStrength * 100) + "%"

                    onClicked: {
                        root.failed = "";
                        if (n.connected || (root.secured(n) && !n.known)) {
                            root.expanded = open_ ? null : n;
                        } else {
                            root.expanded = null;
                            n.connect();
                        }
                    }

                    // Password, for a secured network not yet saved.
                    Row {
                        visible: row.open_ && !row.n.connected
                        spacing: 8
                        topPadding: 4
                        bottomPadding: 8

                        Rectangle {
                            width: 190
                            height: 28
                            radius: Style.rSmall
                            color: Style.s1
                            border.width: Style.outlineWidth
                            border.color: pass.activeFocus ? Style.accent : Style.outline

                            TextInput {
                                id: pass
                                x: 10
                                width: parent.width - 20
                                anchors.verticalCenter: parent.verticalCenter
                                echoMode: TextInput.Password
                                font.family: Style.font
                                font.pixelSize: Style.body
                                color: Style.ink
                                clip: true
                                focus: row.open_
                                onAccepted: go.clicked()

                                Text {
                                    visible: pass.text === ""
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Password"
                                    font: pass.font
                                    color: Style.inkDim
                                }
                            }
                        }

                        ActionButton {
                            id: go
                            text: "Connect"
                            primary: true
                            onClicked: {
                                root.failed = "";
                                row.n.connectWithPsk(pass.text);
                                pass.text = "";
                                root.expanded = null;
                            }
                        }
                    }

                    // Disconnect and Forget, for the connected one.
                    Row {
                        visible: row.open_ && row.n.connected
                        spacing: 8
                        topPadding: 4
                        bottomPadding: 8

                        ActionButton {
                            text: "Disconnect"
                            onClicked: {
                                row.n.disconnect();
                                root.expanded = null;
                            }
                        }
                        ActionButton {
                            text: "Forget"
                            danger: true
                            onClicked: {
                                row.n.forget();
                                root.expanded = null;
                            }
                        }
                    }
                }
            }

            // Hidden networks, enterprise logins and the like stay in the
            // desk menu, which knows nmcli's every option.
            PageRow {
                glyph: "\u{F0493}"
                title: "More Wi-Fi options"
                detail: "Hidden networks, saved networks, editing"
                dim: true
                onClicked: {
                    Panel.open = false;
                    Quickshell.execDetached(["sh", "-c", "~/.config/desk/bin/desk-wifi"]);
                }
            }
        }
    }
}
