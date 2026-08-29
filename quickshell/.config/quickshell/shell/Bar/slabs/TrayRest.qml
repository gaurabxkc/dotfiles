import QtQuick
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import "root:/Config"

// The tray, present only when it has something in it.
//
// This is the clearest case of the profile's rule: an empty tray in the capsule
// bar was still a capsule -- a rounded box with nothing in it, permanently. Here
// the section hides and Slab drops the divider beside it, so the slab shortens
// by exactly the tray's width and the bar reports that nothing is running.
Row {
    id: root

    readonly property int count: SystemTray.items.values.length

    // `present`, not `visible` -- see the protocol note at the top of Slab.qml.
    // Visibility is inherited from the slab, so a slab that reads it to decide
    // whether to draw itself can never see this become true again.
    readonly property bool present: count > 0

    visible: present
    spacing: 10

    Repeater {
        model: SystemTray.items

        IconImage {
            required property var modelData

            anchors.verticalCenter: parent ? parent.verticalCenter : undefined
            implicitSize: 17
            source: modelData.icon

            opacity: iconHover.hovered ? 1.0 : 0.82

            Behavior on opacity {
                NumberAnimation {
                    duration: 150
                }
            }

            HoverHandler {
                id: iconHover
            }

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
