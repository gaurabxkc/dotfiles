import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import "root:/Config"
import "root:/Services"
import "root:/Widgets"
import "root:/lib/Icons.js" as Icons

// The notification indicator, opening onto the tray.
//
// The handle is custom/tray-arrow: it reports notification state and toggles
// the control centre, and the tray items are what it reveals. Getting this
// wrong in the first pass cost the bar its most-used affordance -- the bell
// that turns amber when something is waiting.
//
// Colours are the state triad from state.css:
//   primary   nothing waiting
//   warning   notifications present (also under DND, also inhibited)
//   success   DND on with nothing waiting
//   error     DND and inhibited together
Drawer {
    id: root

    duration: 500

    // #custom-tray-arrow: padding 6px 14px 6px 10px
    handleLeftMargin: 10
    handleRightMargin: 14

    // The click toggles the panel; the drawer still opens on hover. Pinning it
    // on click would fight that.
    pinOnTap: false
    onHandleTapped: Panel.toggle()

    readonly property bool hasNotifications: Notifs.count > 0
    readonly property bool dnd: Notifs.dnd

    Tip {
        item: root
        active: root.hovered
        text: {
            const n = Notifs.count;
            const head = n === 0 ? "No notifications" : n === 1 ? "1 notification" : n + " notifications";
            return head + (root.dnd ? "<br>Do not disturb" : "");
        }
    }

    handle: Icon {
        text: {
            if (root.dnd)
                return root.hasNotifications ? Icons.notifDndSome : Icons.notifDnd;
            return root.hasNotifications ? Icons.notifSome : Icons.notifNone;
        }

        color: {
            if (root.hasNotifications)
                return Theme.warning;
            if (root.dnd)
                return Theme.success;
            return Theme.primary;
        }

        Behavior on color {
            ColorAnimation {
                duration: 150
            }
        }

        // Right-click clears, as it dismissed in waybar.
        TapHandler {
            acceptedButtons: Qt.RightButton
            onTapped: Notifs.clearAll()
        }
    }

    content: Row {
        spacing: 12
        rightPadding: 10

        Repeater {
            model: SystemTray.items

            IconImage {
                required property var modelData

                anchors.verticalCenter: parent.verticalCenter
                implicitSize: 18
                source: modelData.icon

                TapHandler {
                    acceptedButtons: Qt.LeftButton
                    onTapped: modelData.activate()
                }

                TapHandler {
                    acceptedButtons: Qt.MiddleButton
                    onTapped: modelData.secondaryActivate()
                }
            }
        }
    }
}
