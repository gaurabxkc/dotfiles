import QtQuick
import "root:/Config"

// One stat inside a group capsule: a glyph, and a value that appears on click.
//
// This is waybar's format/format-alt pair. Deliberately NOT a Capsule -- the
// CSS gave the capsule to the GROUP (#storage, #system carry the background,
// radius and padding) while the modules inside it got `padding: 0 8px` and no
// background at all. A group is one pill, not two side by side.
Row {
    id: root

    property string icon: ""
    property string value: ""
    property bool expanded: false
    property color tint: Theme.secondaryFixedDim
    property real iconScale: 1.0
    property int sidePadding: 8

    signal activated

    readonly property bool hovered: itemHover.hovered

    HoverHandler {
        id: itemHover
    }

    spacing: 4
    leftPadding: sidePadding
    // padding 0 8px plus margin-right 2px, from the stylesheet. The 2px is what
    // keeps two icons in one group capsule from reading as a single blob.
    rightPadding: sidePadding + 2

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        text: root.icon
        color: root.tint
        scale: root.iconScale
    }

    // Width animates rather than snapping, so a click reads as the value
    // sliding out rather than the whole bar re-laying itself out.
    Item {
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        implicitHeight: label.implicitHeight
        implicitWidth: root.expanded && root.value ? label.implicitWidth : 0

        Behavior on implicitWidth {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        Text {
            id: label
            anchors.right: parent.right
            text: root.value
            color: root.tint
            font.family: Fonts.ui
            font.pointSize: Fonts.size + 1
            font.weight: Fonts.weight
        }
    }

    TapHandler {
        onTapped: {
            root.expanded = !root.expanded;
            root.activated();
        }
    }
}
