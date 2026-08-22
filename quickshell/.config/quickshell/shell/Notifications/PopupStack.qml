import QtQuick
import Quickshell
import Quickshell.Wayland
import "root:/Config"
import "root:/Services"

// The toast column. Top-right, under the bar.
PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    WlrLayershell.namespace: "quickshell:notifications"
    WlrLayershell.layer: WlrLayer.Overlay

    anchors.top: true
    anchors.right: true
    implicitWidth: 380
    implicitHeight: Math.max(1, column.implicitHeight + 20)
    margins.top: Sizing.height + 4
    margins.right: 8
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    visible: Notifs.popups.length > 0

    Column {
        id: column
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        spacing: 8

        Repeater {
            model: Notifs.popups

            Toast {
                required property var modelData
                notification: modelData

                // Animated in QML rather than by a layer rule, which is why
                // decorations.lua marks this namespace noanim.
                opacity: 0
                Component.onCompleted: opacity = 1

                Behavior on opacity {
                    NumberAnimation {
                        duration: 160
                    }
                }
            }
        }
    }
}
