import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import "root:/Config"
import "root:/Widgets"
import "root:/lib/Icons.js" as Icons

// The tray, behind an arrow.
//
// org.kde.StatusNotifierWatcher has exactly one owner, so this cannot run
// alongside waybar's tray -- whichever host registers first gets the items.
// That is why it is the last bar module to go live.
Drawer {
    id: root

    duration: 500

    handle: Icon {
        text: Icons.notifNone
    }

    content: Row {
        spacing: 12

        Repeater {
            model: SystemTray.items

            IconImage {
                required property var modelData
                implicitSize: 18
                source: modelData.icon
                anchors.verticalCenter: parent.verticalCenter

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
