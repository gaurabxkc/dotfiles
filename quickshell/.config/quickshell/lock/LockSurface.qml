import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Services.Mpris
import "root:/Config"
import "root:/lib/Icons.js" as Icons
import "root:/lib/Fmt.js" as Fmt

// The dashboard layout, ported from hyprlock's layout-dashboard.conf.
//
// One of the 21 layout files is ported: the one actually in use. The other
// twenty are HyDE-bundled and unused, and several assume ~/.cache/hyde/wall.set
// -- a path this setup's awww toolchain has never written, as the comment in
// the layout itself says.
//
// Four of the eleven helper scripts retire here rather than being called:
// battery.sh (5s poll) becomes UPower, nowplaying_label.sh and its two
// relatives (2s polls) become Mpris, and the clock's cmd[update:1000] becomes
// SystemClock. All of them were polling because hyprlang has no other way to
// hear about a change.
//
// The palette is bound rather than hardcoded, so unlike the hyprlock layout --
// which pinned its own $mono_* values inline -- the lock screen finally follows
// a theme switch.
Item {
    id: root

    property bool authEnabled: true

    signal unlocked

    Auth {
        id: auth
        fingerprintEnabled: root.authEnabled
        onSucceeded: root.unlocked()
    }

    Component.onCompleted: {
        if (root.authEnabled)
            auth.begin();
        input.forceActiveFocus();
    }

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    readonly property var battery: UPower.displayDevice

    // Tablet mode, read straight from hypr/modules/touch.lua's state file (the
    // lock is its own config, without the shell's Services). Folded back, the
    // keyboard starts open: the hinge has switched the real one off.
    property bool tablet: false
    property bool keyboardOpen: tablet
    FileView {
        path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/desk-touch.state"
        printErrors: false
        onLoaded: {
            const l = text().split("\n");
            root.tablet = l[2] === "on" || (l[2] !== "off" && l[1] === "tablet");
        }
    }

    readonly property var player: {
        const ps = Mpris.players.values;
        for (const p of ps) {
            if (p.trackTitle)
                return p;
        }
        return null;
    }

    // --- Background ------------------------------------------------------
    //
    // hyprlock did blur_passes=3, blur_size=8, brightness=0.15. Qt's blur is
    // not the same filter, so the numbers are matched by eye rather than
    // transcribed; the dark overlay does the brightness reduction.

    Image {
        id: wallpaper
        anchors.fill: parent
        source: Theme.wallpaper ? "file://" + Theme.wallpaper : ""
        fillMode: Image.PreserveAspectCrop
        cache: true
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: wallpaper
        blurEnabled: true
        blur: 1.0
        blurMax: 48
        visible: wallpaper.status === Image.Ready
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.background
        opacity: wallpaper.status === Image.Ready ? 0.55 : 1.0
    }

    // --- Clock and date ---------------------------------------------------

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: parent.height * 0.16
        spacing: 2

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clock.date, "HH:mm")
            color: Theme.onSurface
            font.family: Fonts.ui
            font.pointSize: 84
            font.weight: 200
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(clock.date, "dddd, d MMMM")
            color: Theme.onSurfaceVariant
            font.family: Fonts.ui
            font.pointSize: Fonts.size + 4
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            topPadding: 10
            text: "Welcome back, " + (Quickshell.env("USER") || "")
            color: Theme.primary
            font.family: Fonts.ui
            font.pointSize: Fonts.size + 2
        }
    }

    // --- Input ------------------------------------------------------------

    Rectangle {
        id: field

        anchors.horizontalCenter: parent.horizontalCenter
        y: root.keyboardOpen ? keyboard.y - height - 46 : parent.height / 2 + parent.height * 0.14 - height / 2
        width: 340
        height: 52
        radius: 26
        color: Theme.surfaceContainer
        border.width: 2
        border.color: auth.error ? Theme.error : auth.busy ? Theme.warning : Theme.surfaceContainerHighest

        Behavior on border.color {
            ColorAnimation {
                duration: 160
            }
        }

        // Dots rather than characters, as the hyprlock input-field drew them.
        Row {
            anchors.centerIn: parent
            spacing: 8
            visible: input.text.length > 0

            Repeater {
                model: Math.min(input.text.length, 16)

                Rectangle {
                    width: 9
                    height: 9
                    radius: 4.5
                    color: Theme.onSurface
                }
            }
        }

        Text {
            anchors.centerIn: parent
            visible: input.text.length === 0
            text: auth.busy ? "Checking" : auth.fingerprintEnabled ? "Scan finger or type password" : "Enter password"
            color: Theme.outlineVariant
            font.family: Fonts.ui
            font.pointSize: Fonts.size
        }

        TextInput {
            id: input

            anchors.fill: parent
            opacity: 0
            focus: true
            echoMode: TextInput.Password
            enabled: !auth.busy

            onAccepted: {
                auth.submit(text);
                text = "";
            }

            // A finger on the field opens the keyboard. On the TextInput
            // itself: it would take the press before a handler on the field.
            TapHandler {
                acceptedDevices: PointerDevice.TouchScreen
                onTapped: root.keyboardOpen = true
            }
        }
    }

    // Keyboard toggle, beside the field.
    Rectangle {
        anchors.left: field.right
        anchors.leftMargin: 12
        anchors.verticalCenter: field.verticalCenter
        width: 52
        height: 52
        radius: 26
        color: kbTap.pressed ? Theme.primary : root.keyboardOpen ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.25) : Theme.surfaceContainer
        Text {
            anchors.centerIn: parent
            text: "\u{F030C}"
            font.family: Fonts.symbols
            font.pixelSize: 20
            color: kbTap.pressed ? Theme.onPrimary : root.keyboardOpen ? Theme.primary : Theme.onSurfaceVariant
        }
        TapHandler {
            id: kbTap
            margin: 6
            onTapped: root.keyboardOpen = !root.keyboardOpen
        }
    }

    TouchKeyboard {
        id: keyboard
        visible: root.keyboardOpen
        target: input
        width: Math.min(parent.width - 32, 860)
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height - height - 20
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: field.bottom
        anchors.topMargin: 14
        text: auth.message
        color: auth.error ? Theme.error : Theme.onSurfaceVariant
        font.family: Fonts.ui
        font.pointSize: Fonts.sizeSmall
        visible: text !== ""
    }

    // --- Battery pill -----------------------------------------------------

    Rectangle {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: 40
        width: batteryRow.implicitWidth + 28
        height: 44
        radius: 22
        color: Theme.surfaceContainer
        visible: root.battery && root.battery.isLaptopBattery && !root.keyboardOpen

        Row {
            id: batteryRow
            anchors.centerIn: parent
            spacing: 10

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: {
                    if (!root.battery)
                        return "";
                    if (root.battery.state === UPowerDeviceState.Charging)
                        return Icons.batteryCharging;
                    return Fmt.ramp(Icons.battery, root.battery.percentage);
                }
                font.family: Fonts.symbols
                font.pointSize: Fonts.size + 4
                color: root.battery && root.battery.state === UPowerDeviceState.Charging ? Theme.success : Theme.onSurface
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.battery ? Fmt.percent(root.battery.percentage) : ""
                color: Theme.onSurface
                font.family: Fonts.ui
                font.pointSize: Fonts.size
            }
        }
    }

    // --- Now playing ------------------------------------------------------

    Rectangle {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 40
        width: Math.min(420, playingRow.implicitWidth + 28)
        height: 44
        radius: 22
        color: Theme.surfaceContainer
        visible: root.player !== null && !root.keyboardOpen

        Row {
            id: playingRow
            anchors.centerIn: parent
            spacing: 10

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.player && root.player.isPlaying ? "\u{F0F74}" : "\u{F03E4}"
                font.family: Fonts.symbols
                font.pointSize: Fonts.size + 2
                color: Theme.primary
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: {
                    if (!root.player)
                        return "";
                    const a = root.player.trackArtist || "";
                    const t = root.player.trackTitle || "";
                    return a ? a + " - " + t : t;
                }
                color: Theme.onSurface
                font.family: Fonts.ui
                font.pointSize: Fonts.sizeSmall
                elide: Text.ElideRight
                width: Math.min(implicitWidth, 340)
            }
        }
    }
}
