import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Mpris
import Quickshell.Networking
import Quickshell.Bluetooth
import "root:/Config"
import "root:/Services"
import "root:/Widgets"
import "root:/lib/Icons.js" as Icons
import "root:/lib/Fmt.js" as Fmt

// The swaync control centre.
//
// Same 360px right-hand panel and the same widget order the panel profile
// declares. Two of the util buttons are gone: hyprpicker and galculator were
// never installed on this machine, so they have always been dead clicks.
//
// The three toggle scripts in the sway stow package are absorbed here -- wifi
// and bluetooth are native bindings now, and airplane is the one that still
// shells out because there is no rfkill binding.
PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    property bool open: Panel.open

    WlrLayershell.namespace: "quickshell:panel"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    anchors.top: true
    anchors.right: true
    anchors.bottom: true
    implicitWidth: 376   // 360 panel + 8px margin either side, as swaync had
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    visible: open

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

    readonly property var player: {
        const ps = Mpris.players.values;
        for (const p of ps) {
            if (p.isPlaying)
                return p;
        }
        return ps.length ? ps[0] : null;
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 8
        anchors.topMargin: Sizing.height + 4
        radius: 20
        color: Theme.surfaceContainer

        Column {
            id: content
            anchors.fill: parent
            anchors.margins: 16
            spacing: 14

            // --- Title + DND ---------------------------------------------
            Item {
                width: parent.width
                height: 30

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Notifications"
                    color: Theme.onSurface
                    font.family: Fonts.ui
                    font.pointSize: Fonts.size + 2
                    font.weight: 600
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Notifs.dnd ? Icons.notifDnd : Icons.notifNone
                        font.family: Fonts.symbols
                        font.pointSize: Fonts.size + 2
                        color: Notifs.dnd ? Theme.primary : Theme.onSurfaceVariant

                        TapHandler {
                            onTapped: Notifs.dnd = !Notifs.dnd
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Clear"
                        color: clearHover.hovered ? Theme.primary : Theme.onSurfaceVariant
                        font.family: Fonts.ui
                        font.pointSize: Fonts.sizeSmall

                        HoverHandler {
                            id: clearHover
                        }

                        TapHandler {
                            onTapped: Notifs.clearAll()
                        }
                    }
                }
            }

            // --- Toggle grid ---------------------------------------------
            Row {
                spacing: 8
                visible: Profiles.panelShowsToggles

                Toggle {
                    icon: Networking.wifiEnabled ? (root.activeNetwork ? Fmt.ramp(Icons.wifi, root.activeNetwork.signalStrength) : Icons.netDisconnected) : Icons.netDisabled
                    label: root.activeNetwork ? root.activeNetwork.name.substring(0, 8) : "Wi-Fi"
                    on: Networking.wifiEnabled
                    onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
                }

                Toggle {
                    icon: Bluetooth.devices.values.some(d => d.connected) ? Icons.bluetoothConnected : Icons.bluetooth
                    label: "Bluetooth"
                    on: Bluetooth.defaultAdapter ? Bluetooth.defaultAdapter.enabled : false
                    onToggled: if (Bluetooth.defaultAdapter)
                        Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled
                }

                Toggle {
                    icon: Icons.netDisabled
                    label: "Airplane"
                    on: Rfkill.enabled
                    onToggled: Rfkill.toggle()
                }

                Toggle {
                    icon: Icons.brightness[0]
                    label: "Night"
                    on: Nightlight.enabled
                    onToggled: Nightlight.toggle()
                }
            }

            // --- Now playing ---------------------------------------------
            Rectangle {
                width: parent.width
                height: 68
                radius: 14
                color: Theme.surfaceContainerHigh
                visible: Profiles.panelShowsMedia && root.player !== null

                Row {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 10

                    IconImage {
                        anchors.verticalCenter: parent.verticalCenter
                        implicitSize: 48
                        visible: source != ""
                        source: root.player && root.player.trackArtUrl ? root.player.trackArtUrl : ""
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 130
                        spacing: 2

                        Text {
                            width: parent.width
                            text: root.player ? root.player.trackTitle : ""
                            color: Theme.onSurface
                            font.family: Fonts.ui
                            font.pointSize: Fonts.size
                            elide: Text.ElideRight
                        }

                        Text {
                            width: parent.width
                            text: root.player ? root.player.trackArtist : ""
                            color: Theme.onSurfaceVariant
                            font.family: Fonts.ui
                            font.pointSize: Fonts.sizeSmall
                            elide: Text.ElideRight
                        }
                    }

                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 10

                        Repeater {
                            model: ["previous", "toggle", "next"]

                            Text {
                                required property string modelData
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData === "toggle" ? (root.player && root.player.isPlaying ? "\u{F03E4}" : "\u{F040A}") : modelData === "next" ? "\u{F04AD}" : "\u{F04AB}"
                                font.family: Fonts.symbols
                                font.pointSize: Fonts.size + 2
                                color: Theme.onSurface

                                TapHandler {
                                    onTapped: {
                                        if (!root.player)
                                            return;
                                        if (modelData === "toggle")
                                            root.player.togglePlaying();
                                        else if (modelData === "next")
                                            root.player.next();
                                        else
                                            root.player.previous();
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // --- Volume and brightness -----------------------------------
            Column {
                width: parent.width
                spacing: 10
                visible: Profiles.panelShowsSliders

                Row {
                    width: parent.width
                    spacing: 10

                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Audio.muted ? Icons.volumeMuted : Fmt.ramp(Icons.volume, Audio.volume)
                        color: Theme.onSurface

                        TapHandler {
                            onTapped: Audio.toggleMute()
                        }
                    }

                    Slider {
                        anchors.verticalCenter: parent.verticalCenter
                        implicitWidth: parent.width - 40
                        value: Audio.volume
                        onMoved: v => Audio.setVolume(v)
                    }
                }

                Row {
                    width: parent.width
                    spacing: 10

                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Fmt.ramp(Icons.brightness, Brightness.value)
                        color: Theme.onSurface
                    }

                    Slider {
                        anchors.verticalCenter: parent.verticalCenter
                        implicitWidth: parent.width - 40
                        value: Brightness.value
                        minimum: Brightness.minimum
                        tint: Theme.tertiary
                        onMoved: v => Brightness.setValue(v)
                    }
                }
            }

            // --- Per-app volume ------------------------------------------
            Column {
                width: parent.width
                spacing: 6
                visible: Profiles.panelShowsAppVolume && Audio.streams.length > 0

                Repeater {
                    model: Audio.streams

                    Row {
                        required property var modelData
                        width: content.width
                        spacing: 10

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 90
                            text: modelData.properties && modelData.properties["application.name"] ? modelData.properties["application.name"] : modelData.name
                            color: Theme.onSurfaceVariant
                            font.family: Fonts.ui
                            font.pointSize: Fonts.sizeSmall
                            elide: Text.ElideRight
                        }

                        Slider {
                            anchors.verticalCenter: parent.verticalCenter
                            implicitWidth: parent.width - 110
                            value: modelData.audio ? modelData.audio.volume : 0
                            tint: Theme.tertiary
                            onMoved: v => {
                                if (modelData.audio)
                                    modelData.audio.volume = v;
                            }
                        }
                    }
                }
            }

            // --- Utilities ------------------------------------------------
            Row {
                spacing: 8
                visible: Profiles.panelShowsUtilities

                Toggle {
                    icon: "\u{F0A0F}"
                    label: "Region"
                    onToggled: util.exec("grim -g \"$(slurp)\" - | wl-copy")
                }

                Toggle {
                    icon: "\u{F0567}"
                    label: "Record"
                    onToggled: util.exec("~/.config/hypr/scripts/screenrecord.sh")
                }
            }

            // --- Notification list ----------------------------------------
            ScrollView {
                width: parent.width
                height: content.height - y - 8
                clip: true

                Column {
                    width: parent.width
                    spacing: 8

                    Text {
                        visible: Notifs.count === 0
                        text: "No notifications"
                        color: Theme.outlineVariant
                        font.family: Fonts.ui
                        font.pointSize: Fonts.sizeSmall
                    }

                    Repeater {
                        model: Notifs.history

                        Rectangle {
                            required property var modelData
                            width: parent.width
                            implicitHeight: entry.implicitHeight + 16
                            radius: 12
                            color: Theme.surfaceContainerHigh

                            Column {
                                id: entry
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.margins: 10
                                spacing: 2

                                Text {
                                    width: parent.width
                                    text: modelData.summary
                                    color: Theme.onSurface
                                    font.family: Fonts.ui
                                    font.pointSize: Fonts.sizeSmall
                                    font.weight: 600
                                    elide: Text.ElideRight
                                }

                                Text {
                                    width: parent.width
                                    visible: text !== ""
                                    text: modelData.body
                                    color: Theme.onSurfaceVariant
                                    font.family: Fonts.ui
                                    font.pointSize: Fonts.sizeSmall - 1
                                    wrapMode: Text.Wrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                }
                            }

                            TapHandler {
                                onTapped: Notifs.dismiss(modelData)
                            }
                        }
                    }
                }
            }
        }
    }

    Process {
        id: proc
    }

    QtObject {
        id: util
        function exec(cmd) {
            proc.running = false;
            proc.command = ["sh", "-c", cmd];
            proc.running = true;
        }
    }
}
