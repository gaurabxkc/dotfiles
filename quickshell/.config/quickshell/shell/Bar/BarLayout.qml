import QtQuick
import "root:/Config"
import "root:/Services"
import "root:/Widgets"
import "modules" as Modules
import "cockpit" as Cockpit

// One of the bar's three boxes: the module names from the bar profile, mapped
// onto components and laid out the way a GtkBox laid them out.
//
// The names are exactly the ones theme-set's bar profiles use, so switching
// BAR still rearranges the bar. Spacing is waybar's "spacing" and nothing
// more: each module is a Pill that carries its own CSS margin, and a module
// that reports `shown: false` drops out of the row, gap and all.
//
// An unmapped name renders as a visible placeholder rather than vanishing.
// waybar dropped unknown modules silently, which is how a typo in a profile
// costs an afternoon.
Row {
    id: root

    property var names: []

    // Held back in tablet mode, where the zoomed bar has ~1230 px (landscape)
    // or ~770 px (portrait) and the touch dock adds three buttons. Landscape
    // loses only the CPU chip, whose drawer would otherwise push the right
    // side into the clock; portrait also loses readings the control centre
    // already gives (media, brightness) and the desk doctor.
    readonly property var drops: !Tablet.active ? [] : Tablet.portrait ? ["group/sysmon", "custom/doctor", "group/brightness", "group/nowplaying"] : ["group/sysmon"]

    spacing: Sizing.spacing
    height: Sizing.height

    Repeater {
        model: root.names

        Loader {
            required property var modelData

            sourceComponent: root.componentFor(modelData)
            visible: item ? item.shown !== false && root.drops.indexOf(modelData) === -1 : false
            onLoaded: if (item && item.pendingName !== undefined)
                item.pendingName = modelData
        }
    }

    function componentFor(name) {
        switch (name) {
        // --- cockpit -------------------------------------------------------
        case "custom/logo":
            return cLogo;
        case "group/workspaces":
            return cWsStrip;
        case "group/nowplaying":
            return cNowPlaying;
        case "clock":
            return cClock;
        case "custom/touch-float":
            return cTouchFloat;
        case "custom/touch-close":
            return cTouchClose;
        case "custom/osk":
            return cOsk;
        case "privacy":
            return cPrivacy;
        case "idle_inhibitor":
            return cIdle;
        case "systemd-failed-units":
            return cFailed;
        case "custom/doctor":
            return cDoctor;
        case "group/sysmon":
            return cSysMon;
        case "group/brightness":
            return cBrightness;
        case "group/audio":
            return cAudio;
        case "group/connections":
            return cConnections;
        case "battery":
            return cBattery;
        case "group/tray-group":
            return cTray;
        // --- the other profiles, not yet re-measured (stage 6) -------------
        case "group/storage":
            return cStorage;
        case "group/system":
            return cSystem;
        case "hyprland/workspaces":
            return cWorkspaces;
        case "group/distro-group":
            return cLauncher;
        case "custom/media":
            return cMedia;
        case "custom/power":
            return cPower;
        default:
            return cPending;
        }
    }

    Component { id: cLogo; Cockpit.Logo {} }
    Component { id: cWsStrip; Cockpit.WsStrip {} }
    Component { id: cNowPlaying; Cockpit.NowPlaying {} }
    Component { id: cClock; Cockpit.ClockChip {} }
    Component { id: cPrivacy; Cockpit.Privacy {} }
    Component { id: cIdle; Cockpit.IdleChip {} }
    Component { id: cFailed; Cockpit.FailedUnits {} }
    Component { id: cDoctor; Cockpit.Doctor {} }
    Component { id: cSysMon; Cockpit.SysMon {} }
    Component { id: cBrightness; Cockpit.BrightnessChip {} }
    Component { id: cAudio; Cockpit.AudioChip {} }
    Component { id: cConnections; Cockpit.ConnChip {} }
    Component { id: cBattery; Cockpit.BatteryChip {} }
    Component { id: cTray; Cockpit.TrayChip {} }

    Component {
        id: cTouchFloat
        Cockpit.TouchButton {
            statusCommand: "~/.config/desk/bin/desk-touch-status float"
            action: "~/.config/desk/bin/desk-touch-window float"
            glyph: "󰡦"
        }
    }

    Component {
        id: cTouchClose
        Cockpit.TouchButton {
            statusCommand: "~/.config/desk/bin/desk-touch-status close"
            action: "~/.config/desk/bin/desk-touch-window close"
            glyph: "󰅖"
            danger: true
        }
    }

    Component {
        id: cOsk
        Cockpit.TouchButton {
            statusCommand: "~/.config/desk/bin/desk-osk-status"
            action: "~/.config/desk/bin/desk-osk toggle"
            glyph: "󰌌"
        }
    }

    // --- Legacy -------------------------------------------------------------
    //
    // The August modules, written against the capsules profile by eye. They
    // are kept running for the four profiles that still use them and get the
    // same treatment cockpit got -- measured against waybar -- in stage 6.
    component Legacy: Item {
        default property alias content: holder.data
        property bool shown: true

        implicitWidth: holder.width + Sizing.marginH * 2
        implicitHeight: Sizing.height

        Item {
            id: holder
            anchors.centerIn: parent
            width: childrenRect.width
            height: childrenRect.height
        }
    }

    Component {
        id: cStorage
        Legacy {
            Capsule {
                Modules.Disk {}
                Modules.Mem {}
            }
        }
    }

    Component {
        id: cSystem
        Legacy {
            Capsule {
                Modules.Temp {}
                Modules.Cpu {}
            }
        }
    }

    Component {
        id: cWorkspaces
        Legacy {
            Capsule {
                Modules.Workspaces {}
            }
        }
    }

    Component {
        id: cLauncher
        Legacy {
            Capsule {
                leftPadding: 0
                rightPadding: 0
                Modules.LauncherDrawer {}
            }
        }
    }

    Component {
        id: cMedia
        Legacy {
            Modules.MediaEq {
                leftPadding: 14
                rightPadding: 14
            }
        }
    }

    Component {
        id: cPower
        Legacy {
            Modules.Power {
                leftPadding: 10
                rightPadding: 15
            }
        }
    }

    // Not mapped. Shows the name so the gap is legible on the bar instead of
    // being a hole you have to count capsules to notice.
    Component {
        id: cPending
        Pill {
            id: pending
            property string pendingName: ""
            padL: 12
            padR: 12

            Txt {
                anchors.verticalCenter: parent.verticalCenter
                text: pending.pendingName
                color: Theme.outlineVariant
            }
        }
    }
}
