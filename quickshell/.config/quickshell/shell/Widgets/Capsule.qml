import QtQuick
import "root:/Config"

// One module pill.
//
// Metrics are transcribed from the waybar stylesheet, because "close enough"
// reads as wrong at a glance. Three things matter and all three were missed the
// first time:
//
//   margin: 4px 5px      Every capsule carries it. With waybar's spacing:6 that
//                        puts 16px between neighbours (5+6+5), not 6. This is
//                        most of why the first pass looked cramped.
//
//   height               The vertical margin makes every capsule exactly
//                        bar - 8 tall, uniform regardless of content. Sizing
//                        each one to its own content gives a ragged row.
//
//   padding              Per-module, and often asymmetric: battery 6px 16px,
//                        clock 6px 10px 6px 16px, power 6px 15px 6px 10px,
//                        media 6px 14px, groups 6px 6px. A flat value flattens
//                        the rhythm the bar was tuned to.
Rectangle {
    id: root

    default property alias content: row.data

    property int spacing: 0
    property int leftPadding: Sizing.paddingH
    property int rightPadding: Sizing.paddingH
    property bool hoverable: true
    property color hoverColor: Theme.surfaceContainerHigh

    readonly property bool hovered: hover.hovered

    implicitWidth: row.implicitWidth + leftPadding + rightPadding
    implicitHeight: Sizing.height - Sizing.marginV * 2
    radius: Sizing.capsuleRadius
    color: hoverable && hovered ? hoverColor : Theme.surfaceContainer

    // 150ms ease, as the stylesheet had it. Kept on the capsule rather than the
    // children so a drawer does not flicker as the pointer crosses between its
    // child modules.
    Behavior on color {
        ColorAnimation {
            duration: 150
        }
    }

    Row {
        id: row

        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.leftMargin: root.leftPadding
        spacing: root.spacing
    }

    HoverHandler {
        id: hover
    }
}
