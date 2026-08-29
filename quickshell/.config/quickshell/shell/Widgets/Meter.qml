import QtQuick
import "root:/Config"

// A labelled bar for one system reading, used down the right slab's reveal.
//
// Deliberately not Slider: that is a control and looks like one, with a 12px
// knob. This is a readout, so it has no knob and no hit area, and it borrows
// the trough colour rather than the fill colour so the two do not read as the
// same kind of object sitting in the same panel.
Item {
    id: root

    property string label: ""
    property string value: ""
    property real fraction: 0
    property color tint: Theme.secondaryFixedDim

    implicitHeight: labelText.implicitHeight + 6
    implicitWidth: 180

    Text {
        id: labelText
        anchors.left: parent.left
        anchors.top: parent.top
        text: root.label
        color: Theme.onSurfaceVariant
        font.family: Fonts.ui
        font.pointSize: Fonts.sizeSmall
    }

    Text {
        anchors.right: parent.right
        anchors.top: parent.top
        text: root.value
        color: root.tint
        font.family: Fonts.mono
        font.pointSize: Fonts.sizeSmall
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 3
        radius: 1.5
        color: Theme.outlineVariant

        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: parent.width * Math.max(0, Math.min(1, root.fraction))
            radius: parent.radius
            color: root.tint

            Behavior on width {
                NumberAnimation {
                    duration: 300
                    easing.type: Easing.OutCubic
                }
            }
        }
    }
}
