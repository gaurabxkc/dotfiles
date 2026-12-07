import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Networking
import Quickshell.Bluetooth
import "root:/Config"
import "root:/Services"
import "root:/Notifications"
import "root:/Widgets"
import "../lib/ShVars.js" as Sh

// The control centre, replacing swaync's.
//
// Geometry measured off swaync: the panel is PANEL_WIDTH + 2 x 14 padding +
// 2 x 2 border wide, 8px under the bar and 8px off the right and bottom
// edges, radius 20, padding 20 14. The widgets, their order and which of
// them appear come from the active panel profile (theme/panels/<PANEL>.sh),
// which is what theme-set used to write into swaync's config.json.
PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    WlrLayershell.namespace: "quickshell:panel"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: Panel.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    // The whole screen, so a click outside the panel closes it, as swaync's
    // did. Only the panel itself is painted.
    // Only as wide as the panel. It used to cover the screen so a click
    // outside could close it; Hyprland's focus grab does that now, and a
    // panel-sized window costs a fraction of a full-screen one's buffers.
    anchors {
        top: true
        bottom: true
        right: true
    }
    implicitWidth: Math.ceil((root.innerWidth + 32 + 7.5 + 12) * Tablet.zoom)
    color: "transparent"

    HyprlandFocusGrab {
        windows: [root]
        active: Panel.open
        onCleared: Panel.dismiss()
    }
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    // Slides in from the right, as swaync's control centre did.
    property real offset: Panel.open ? 0 : panel.width + 20
    Behavior on offset {
        NumberAnimation {
            duration: 200
            easing.type: Easing.OutCubic
        }
    }
    visible: Panel.open || offset < panel.width + 20

    // --- the panel profile ------------------------------------------------
    property var profile: ({ PANEL_WIDTH: "360", PANEL_WIDGETS: ["title", "dnd", "buttons-grid#toggles", "mpris", "volume", "backlight", "buttons-grid#utils", "notifications"] })
    readonly property int innerWidth: parseInt(profile.PANEL_WIDTH || "360", 10)
    readonly property var widgets: profile.PANEL_WIDGETS || []

    FileView {
        path: Theme.themeDir + "/panels/" + (Theme.state.PANEL || "full") + ".sh"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const p = Sh.parse(text());
            if (p.PANEL_WIDGETS)
                root.profile = p;
        }
    }

    function has(w) {
        return widgets.indexOf(w) !== -1;
    }

    // Close on a click outside, and on Escape.
    // TapHandlers do not stop one another: a tap on a tile also reaches this
    // one, so it checks the tap really missed the panel before closing.
    TapHandler {
        id: outsideTap
        onTapped: eventPoint => {
            const p = panel.mapFromItem(outsideTap.parent, eventPoint.position);
            if (!panel.contains(p))
                Panel.dismiss();
        }
    }

    Item {
        anchors.fill: parent
        focus: Panel.open
        Keys.onEscapePressed: Panel.open = false
    }

    // Finger-sized in tablet mode; see Widgets/Zoom.qml.
    Zoom {
        Rectangle {
            id: panel

            // The window already starts under the bar's exclusive zone, so this is
            // just swaync's control-center-margin-top.
            readonly property real topEdge: 8

            x: parent.width - width - 7.5 + root.offset
            y: topEdge
            width: root.innerWidth + 32
            height: parent.height - topEdge - 7.5
            radius: Look.radiusPanel
            color: Look.bgPanel
            border.width: 2
            border.color: Look.borderGlass

            // Swallow clicks so they do not reach the close-on-outside handler.
            TapHandler {}

            Column {
                id: stackCol

                visible: Panel.page === ""
                x: 16
                y: 22
                width: root.innerWidth

                // title: "Notification Center" and Clear All.
                Rectangle {
                    visible: root.has("title")
                    width: parent.width
                    height: 50
                    radius: Look.radiusWidget
                    color: Look.bgWidget

                    Rectangle {
                        anchors.bottom: parent.bottom
                        x: 6
                        width: parent.width - 12
                        height: 1
                        color: Look.borderSubtle
                    }

                    Txt {
                        x: 19
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Notification Center"
                        family: Look.font
                        px: 16
                        weight: 400
                        color: Look.textPrimary
                    }

                    Rectangle {
                        id: clear
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        width: clearLabel.implicitWidth + 22
                        height: 34
                        radius: Look.radiusBtn
                        color: clearHover.hovered ? Look.hoverDim : Look.bgTile
                        border.width: 1
                        border.color: Look.borderGlass

                        Txt {
                            id: clearLabel
                            anchors.centerIn: parent
                            text: "Clear All"
                            family: Look.font
                            px: 16
                            weight: 400
                            color: clearHover.hovered ? Look.textPrimary : Look.btnOff
                        }
                        HoverHandler {
                            id: clearHover
                        }
                        TapHandler {
                            onTapped: Notifs.clearAll()
                        }
                    }
                }

                Item {
                    visible: root.has("title")
                    width: 1
                    height: 10.8
                }

                // dnd
                Rectangle {
                    visible: root.has("dnd")
                    width: parent.width
                    height: 41.7
                    radius: Look.radiusWidget
                    color: Look.bgWidget

                    Txt {
                        x: 18
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Do Not Disturb"
                        family: Look.font
                        px: 16
                        weight: 400
                        color: Look.textPrimary
                    }

                    Rectangle {
                        id: sw
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        width: 52
                        height: 30
                        radius: 15
                        color: Notifs.dnd ? Look.btnOn : Look.bgTile
                        border.width: 1
                        border.color: Look.borderGlass

                        Behavior on color {
                            ColorAnimation {
                                duration: Look.mid
                            }
                        }

                        Rectangle {
                            width: 14
                            height: 14
                            radius: 7
                            anchors.verticalCenter: parent.verticalCenter
                            x: Notifs.dnd ? parent.width - width - 9 : 9
                            color: Look.btnOff

                            Behavior on x {
                                NumberAnimation {
                                    duration: Look.mid
                                    easing.type: Easing.InOutQuad
                                }
                            }
                        }

                        TapHandler {
                            onTapped: Notifs.dnd = !Notifs.dnd
                        }
                    }
                }

                component Gap: Item {
                    width: 1
                    height: 8.3
                }

                component Grid: Rectangle {
                    default property alias tiles: row.data
                    width: stackCol.width
                    height: 70
                    radius: Look.radiusWidget
                    color: Look.bgWidget

                    Row {
                        id: row
                        x: 14.2
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 12
                    }
                }

                Gap {
                    visible: root.has("buttons-grid#toggles")
                }

                Grid {
                    visible: root.has("buttons-grid#toggles")

                    PanelToggle {
                        page: "wifi"
                        glyph: "\u{F05A9}"
                        command: "~/.config/sway/scripts/wifi-toggle.sh toggle"
                        updateCommand: "~/.config/sway/scripts/wifi-toggle.sh status"
                        polling: Panel.open
                    }
                    PanelToggle {
                        page: "bluetooth"
                        glyph: "\u{F00AF}"
                        command: "~/.config/sway/scripts/bluetooth-toggle.sh toggle"
                        updateCommand: "~/.config/sway/scripts/bluetooth-toggle.sh status"
                        polling: Panel.open
                    }
                    PanelToggle {
                        glyph: "\u{F001D}"
                        command: "~/.config/sway/scripts/airplane-toggle.sh toggle"
                        updateCommand: "~/.config/sway/scripts/airplane-toggle.sh status"
                        polling: Panel.open
                    }
                    PanelToggle {
                        glyph: "\u{F06E8}"
                        command: "~/.config/hypr/scripts/nightlight.sh toggle"
                        updateCommand: "~/.config/hypr/scripts/nightlight.sh swaync"
                        polling: Panel.open
                    }
                }

                Gap {
                    visible: root.has("mpris") && media.visible
                }

                Media {
                    id: media
                    visible: root.has("mpris") && players.length > 0
                    width: parent.width
                }

                Gap {
                    visible: root.has("volume")
                }

                // volume: the default sink, and per-app volumes behind the button.
                Rectangle {
                    id: vol
                    property bool perApp: false
                    visible: root.has("volume")
                    width: parent.width
                    height: 53.3 + (perApp ? apps.implicitHeight + 6 : 0)
                    radius: Look.radiusWidget
                    color: Look.bgWidget
                    border.width: 1
                    border.color: Look.borderSubtle

                    Text {
                        x: 15
                        y: 26.6 - height / 2
                        text: Audio.muted ? "\u{F075F}" : "\u{F057E}"
                        font.family: Fonts.symbols
                        font.pixelSize: 16
                        color: Look.textPrimary
                        TapHandler {
                            onTapped: Audio.toggleMute()
                        }
                    }

                    WSlider {
                        x: 40
                        y: 26.6 - height / 2
                        width: parent.width - 40 - 62
                        value: Audio.volume
                        onMoved: v => Audio.setVolume(v)
                    }

                    Rectangle {
                        x: parent.width - 52
                        y: 26.6 - height / 2
                        width: 37
                        height: 37
                        radius: Look.radiusBtn
                        color: Look.hoverDim
                        Text {
                            anchors.centerIn: parent
                            text: vol.perApp ? "\u{F0140}" : "\u{F0143}"
                            font.family: Fonts.symbols
                            font.pixelSize: 20
                            color: Look.textPrimary
                        }
                        TapHandler {
                            onTapped: vol.perApp = !vol.perApp
                        }
                    }

                    Column {
                        id: apps
                        visible: vol.perApp
                        x: 15
                        y: 53.3
                        width: parent.width - 30
                        spacing: 6

                        Repeater {
                            model: Audio.streams.filter(s => s.audio)

                            Item {
                                required property var modelData
                                width: apps.width
                                height: 30

                                Txt {
                                    width: 90
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: (parent.modelData.properties["application.name"] || parent.modelData.description || parent.modelData.name || "")
                                    family: Look.font
                                    px: 12
                                    weight: 400
                                    color: Look.textSecondary
                                    wrapWidth: 86
                                    maxLines: 1
                                }

                                WSlider {
                                    x: 96
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 96
                                    value: parent.modelData.audio.volume
                                    onMoved: v => parent.modelData.audio.volume = v
                                }
                            }
                        }
                    }
                }

                Gap {
                    visible: root.has("backlight")
                }

                Rectangle {
                    visible: root.has("backlight")
                    width: parent.width
                    height: 39.2
                    radius: Look.radiusWidget
                    color: Look.bgWidget
                    border.width: 1
                    border.color: Look.borderSubtle

                    Text {
                        x: 15
                        anchors.verticalCenter: parent.verticalCenter
                        text: "\u{F00E0}"
                        font.family: Fonts.symbols
                        font.pixelSize: 16
                        color: Look.textPrimary
                    }

                    // swaync's backlight scale is linear in the raw value.
                    WSlider {
                        x: 40
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 40 - 18
                        value: Brightness.value
                        onMoved: v => Brightness.setValue(v)
                    }
                }

                Gap {
                    visible: root.has("buttons-grid#utils")
                }

                Grid {
                    visible: root.has("buttons-grid#utils")

                    // Area screenshot to the clipboard. The panel closes first so
                    // it is not in the picture.
                    Tile {
                        glyph: "\u{F0A6D}"
                        onClicked: root.runClosed("grim -g \"$(slurp)\" - | wl-copy")
                    }
                    PanelToggle {
                        glyph: "\u{F0E51}"
                        command: "~/.config/hypr/scripts/screenrecord.sh toggle"
                        updateCommand: "~/.config/hypr/scripts/screenrecord.sh status"
                        polling: Panel.open
                    }
                    Tile {
                        glyph: "\u{F020A}"
                        onClicked: root.runClosed("hyprpicker -a")
                    }
                    Tile {
                        glyph: "\u{F0A9A}"
                        onClicked: root.runClosed("galculator")
                    }
                }

                // Tablet: shown while the screen is folded back or the mode is
                // forced either way -- with the lid open on "auto" it would be
                // four buttons for a keyboard user to ignore.
                readonly property bool touchRow: Tablet.folded || Tablet.override !== "auto"

                Gap {
                    visible: stackCol.touchRow
                }

                Grid {
                    visible: stackCol.touchRow

                    // auto -> off -> on: whether tablet mode follows the hinge.
                    Tile {
                        glyph: "\u{F04F6}"
                        active: Tablet.active
                        badge: Tablet.override
                        onClicked: Tablet.cycle()
                    }
                    Tile {
                        glyph: "\u{F030C}"
                        active: Osk.shown
                        onClicked: Osk.toggle()
                    }
                    // A quarter turn by hand, for when the accelerometer
                    // guesses wrong (lying flat, mostly).
                    Tile {
                        glyph: "\u{F0467}"
                        onClicked: Quickshell.execDetached(["hyprctl", "eval", "DeskTouch.rotate(" + ((Tablet.transform + 1) % 4) + ")"])
                    }
                    // Rotation lock: stay in tablet mode, ignore the sensor.
                    Tile {
                        glyph: Tablet.locked ? "\u{F033E}" : "\u{F0340}"
                        active: Tablet.locked
                        onClicked: Tablet.setLock(!Tablet.locked)
                    }
                }

                Gap {
                    visible: root.has("notifications")
                    height: 26.7
                }
            }

            // --- a page: Wi-Fi or Bluetooth -------------------------------------
            Item {
                visible: Panel.page !== ""
                x: 16
                y: 22
                width: root.innerWidth
                height: panel.height - 22 - 20

                // Header: back, the title, and the radio's own switch.
                Rectangle {
                    id: pageHead
                    width: parent.width
                    height: 50
                    radius: Look.radiusWidget
                    color: Look.bgWidget

                    Rectangle {
                        x: 8
                        anchors.verticalCenter: parent.verticalCenter
                        width: 34
                        height: 34
                        radius: Style.rSmall
                        color: backHover.hovered ? Style.s3 : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: "\u{F0141}"
                            font.family: Style.symbols
                            font.pixelSize: 18
                            color: Style.ink
                        }
                        HoverHandler {
                            id: backHover
                        }
                        TapHandler {
                            onTapped: Panel.page = ""
                        }
                    }

                    Txt {
                        x: 50
                        anchors.verticalCenter: parent.verticalCenter
                        text: Panel.page === "wifi" ? "Wi-Fi" : "Bluetooth"
                        px: Style.title
                        weight: Style.strong
                        color: Style.ink
                    }

                    Rectangle {
                        readonly property bool on: Panel.page === "wifi" ? Networking.wifiEnabled : (Bluetooth.defaultAdapter ? Bluetooth.defaultAdapter.enabled : false)
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        width: 44
                        height: 24
                        radius: 12
                        color: on ? Style.onFill : Style.s2
                        border.width: Style.outlineWidth
                        border.color: on ? Style.accent : Style.outline

                        Rectangle {
                            width: 16
                            height: 16
                            radius: 8
                            anchors.verticalCenter: parent.verticalCenter
                            x: parent.on ? parent.width - width - 4 : 4
                            color: parent.on ? Style.accent : Style.inkDim
                            Behavior on x {
                                NumberAnimation {
                                    duration: Style.fast
                                }
                            }
                        }

                        TapHandler {
                            onTapped: {
                                if (Panel.page === "wifi")
                                    Networking.wifiEnabled = !Networking.wifiEnabled;
                                else
                                    // Through rfkill, as the Bluetooth toggle does: the radio
                                    // here is normally soft-blocked when off, and BlueZ alone
                                    // cannot power a blocked adapter.
                                    Quickshell.execDetached(["rfkill", (Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled) ? "block" : "unblock", "bluetooth"]);
                            }
                        }
                    }
                }

                Loader {
                    y: pageHead.height + 10
                    width: parent.width
                    height: parent.height - y
                    sourceComponent: Panel.page === "wifi" ? wifiPage : Panel.page === "bluetooth" ? btPage : null
                }

                Component {
                    id: wifiPage
                    WifiPage {}
                }
                Component {
                    id: btPage
                    BluetoothPage {}
                }
            }

            Groups {
                visible: root.has("notifications") && Panel.page === ""
                x: 0
                y: stackCol.y + stackCol.implicitHeight
                width: panel.width
                height: panel.height - y - 20
            }
        }
    }

    function runClosed(cmd) {
        Panel.open = false;
        Quickshell.execDetached(["sh", "-c", "sleep 0.3; " + cmd]);
    }

}
