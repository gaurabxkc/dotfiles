import QtQuick
import "root:/Config"
import "root:/Widgets"
import "modules" as Modules

// Maps the module names in the bar profile onto components.
//
// The names are exactly the ones theme-set's bar profiles already use, so
// switching BAR still rearranges the bar -- it just does it by rebinding a
// list here instead of regenerating config.jsonc and signalling a reload.
//
// An unmapped name renders as a visible placeholder rather than vanishing.
// waybar dropped unknown modules silently, which is how a typo in a profile
// could cost an afternoon.
Row {
    id: root

    property var names: []

    spacing: Sizing.spacing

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
        default:
            return cPending;
        }
    }

    Component {
        id: cStorage
        Capsule {
            spacing: 0
            Modules.Disk {}
            Modules.Mem {}
        }
    }

    Component {
        id: cSystem
        Capsule {
            spacing: 0
            Modules.Temp {}
            Modules.Cpu {}
        }
    }

    Component {
        id: cClock
        Modules.Clock {}
    }

    Component {
        id: cBattery
        Modules.Battery {}
    }

    // Not ported yet. Shows the name so the gap is legible on the bar instead
    // of being a hole you have to count capsules to notice.
    Component {
        id: cPending
        Capsule {
            id: pending
            property string label: ""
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
