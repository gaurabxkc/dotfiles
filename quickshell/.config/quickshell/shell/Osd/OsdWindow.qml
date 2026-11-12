import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "root:/Config"
import "root:/Services"
import "root:/Widgets"

// The volume, mic, brightness and power-profile pop-up.
//
// Swaync drew these as notifications in the corner, mixed in with real
// ones. This is its own small card at the bottom centre, in Style, that a
// held key updates in place and that goes away 1.5s after the last change.
PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    WlrLayershell.namespace: "quickshell:osd"
    WlrLayershell.layer: WlrLayer.Overlay
    anchors.bottom: true
    margins.bottom: 72
    exclusionMode: ExclusionMode.Ignore
    // Grows with the label: "70%" and "Performance" share one bar length.
    implicitWidth: 20 + 50 + 170 + 16 + label.implicitWidth + 16
    implicitHeight: 76
    color: "transparent"
    mask: Region {}

    property real shown: Osd.visible ? 1 : 0
    Behavior on shown {
        NumberAnimation {
            duration: Style.mid
            easing.type: Easing.OutCubic
        }
    }
    visible: Osd.visible || shown > 0.01

    Connections {
        target: Osd
        function onSerialChanged() {
            hide.restart();
        }
    }

    Timer {
        id: hide
        interval: 1500
        onTriggered: Osd.visible = false
    }

    RectangularShadow {
        anchors.fill: card
        radius: card.radius
        offset.y: 3
        blur: 14
        color: Style.shadow
        opacity: card.opacity
    }

    Rectangle {
        id: card

        x: 10
        y: 10 + (1 - root.shown) * 8
        width: parent.width - 20
        height: parent.height - 20
        radius: Style.rLarge
        color: Style.s0
        border.width: Style.outlineWidth
        border.color: Style.outline
        opacity: root.shown

        Text {
            id: icon
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            width: 22
            horizontalAlignment: Text.AlignHCenter
            text: Osd.glyph
            font.family: Style.symbols
            font.pixelSize: 18
            color: Style.accent
            renderType: Text.QtRendering
        }

        Rectangle {
            id: track
            x: 50
            anchors.verticalCenter: parent.verticalCenter
            width: 170
            height: 6
            radius: 3
            color: Style.s3

            Rectangle {
                width: parent.width * Osd.value / 100
                height: parent.height
                radius: 3
                color: Style.accent

                Behavior on width {
                    NumberAnimation {
                        duration: 90
                    }
                }
            }
        }

        Txt {
            id: label
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            text: Osd.label
            px: Style.body
            weight: Style.strong
            color: Style.ink
        }
    }
}
