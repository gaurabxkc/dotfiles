import QtQuick
import Quickshell
import Quickshell.Wayland
import "root:/Config"
import "root:/Services"
import "root:/Widgets"
import "root:/lib/Fmt.js" as Fmt

// A view onto Services/Osd. One per monitor.
//
// The surface is only mapped while something is being shown -- a permanently
// mapped overlay would sit above fullscreen video for the whole session.
PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    WlrLayershell.namespace: "quickshell:osd"
    WlrLayershell.layer: WlrLayer.Overlay

    anchors.bottom: true
    implicitWidth: 280
    implicitHeight: 64
    margins.bottom: 120
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    visible: Osd.shown

    // Pointer-transparent, like the tooltip. This sits over the middle of the
    // screen whenever the volume moves; taking input there would eat clicks on
    // whatever is underneath for the second and a half it is up.
    mask: Region {}

    Rectangle {
        anchors.fill: parent
        radius: Sizing.capsuleRadius
        color: Theme.surfaceContainer

        Row {
            anchors.centerIn: parent
            spacing: 14

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                text: Osd.icon
                color: Osd.tint
                scale: 1.4
            }

            Slider {
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: 150
                value: Osd.value
                tint: Osd.tint
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Fmt.percent(Osd.value)
                color: Theme.secondaryFixedDim
                font.family: Fonts.ui
                font.pointSize: Fonts.size
                font.weight: Fonts.weight
                width: 36
                horizontalAlignment: Text.AlignRight
            }
        }
    }
}
