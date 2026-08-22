import QtQuick
import "root:/Config"
import "root:/Widgets"
import "modules" as Modules

// Maps the module names in the bar profile onto components.
//
// The names are exactly the ones theme-set's bar profiles already use, so
// switching BAR still rearranges the bar -- it just does it by rebinding a list
// here instead of regenerating config.jsonc and signalling a reload.
//
// An unmapped name renders as a visible placeholder rather than vanishing.
// waybar dropped unknown modules silently, which is how a typo in a profile
// costs an afternoon.
//
// The paddings below are not arbitrary. Each is the value that module carried
// in the stylesheet, several of them asymmetric -- the clock is 16 left and 10
// right because the glyph needs air on the outside and the digits do not. A
// flat value looks tidy in the source and wrong on screen.
Row {
    id: root

    property var names: []

    // margin 4px 5px on every capsule, plus waybar's spacing:6, puts 16px
    // between neighbours. Reproduced as spacing here because a QML Row has no
    // margin of its own.
    spacing: Sizing.spacing + Sizing.marginH * 2

    Repeater {
        model: root.names

        Loader {
            required property var modelData
            anchors.verticalCenter: parent ? parent.verticalCenter : undefined
            sourceComponent: root.componentFor(modelData)

            // The placeholder is the only component that wants to know which
            // name it stood in for.
            onLoaded: if (item && item.label !== undefined)
                item.label = modelData
        }
    }

    function componentFor(name) {
        switch (name) {
        case "group/storage":
            return cStorage;
        case "group/system":
            return cSystem;
        case "clock":
            return cClock;
        case "battery":
            return cBattery;
        case "hyprland/workspaces":
            return cWorkspaces;
        case "group/distro-group":
            return cLauncher;
        case "group/audio":
            return cAudio;
        case "group/brightness":
            return cBrightness;
        case "group/connections":
            return cConnections;
        case "group/tray-group":
            return cTray;
        case "custom/media":
            return cMedia;
        case "custom/power":
            return cPower;
        default:
            return cPending;
        }
    }

    // --- Groups: capsule 6px, children 8px each side -----------------------

    Component {
        id: cStorage
        Capsule {
            Modules.Disk {}
            Modules.Mem {}
        }
    }

    Component {
        id: cSystem
        Capsule {
            Modules.Temp {}
            Modules.Cpu {}
        }
    }

    Component {
        id: cWorkspaces
        Capsule {
            Modules.Workspaces {}
        }
    }

    // --- Drawers -----------------------------------------------------------
    //
    // The group capsule keeps 6px; the handle icon carries margin-left 8 and
    // margin-right 12 from the stylesheet, which is what stops the icon sitting
    // flush against the slider when the drawer opens.

    Component {
        id: cLauncher
        Capsule {
            leftPadding: 0
            rightPadding: 0
            Modules.LauncherDrawer {}
        }
    }

    Component {
        id: cAudio
        Capsule {
            Modules.AudioDrawer {}
        }
    }

    Component {
        id: cBrightness
        Capsule {
            Modules.BrightDrawer {}
        }
    }

    Component {
        id: cConnections
        Capsule {
            Modules.ConnDrawer {}
        }
    }

    Component {
        id: cTray
        Capsule {
            leftPadding: 0
            rightPadding: 0
            Modules.TrayDrawer {}
        }
    }

    // --- Standalone capsules ------------------------------------------------

    Component {
        id: cMedia
        Modules.MediaEq {
            leftPadding: 14
            rightPadding: 14
        }
    }

    Component {
        id: cBattery
        Modules.Battery {
            leftPadding: 16
            rightPadding: 16
        }
    }

    Component {
        id: cClock
        Modules.Clock {
            leftPadding: 16
            rightPadding: 10
        }
    }

    Component {
        id: cPower
        Modules.Power {
            leftPadding: 10
            rightPadding: 15
        }
    }

    // Not mapped. Shows the name so the gap is legible on the bar instead of
    // being a hole you have to count capsules to notice.
    Component {
        id: cPending
        Capsule {
            id: pending
            property string label: ""
            leftPadding: 12
            rightPadding: 12

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: pending.label
                color: Theme.outlineVariant
                font.family: Fonts.ui
                font.pointSize: Fonts.sizeSmall
            }
        }
    }
}
