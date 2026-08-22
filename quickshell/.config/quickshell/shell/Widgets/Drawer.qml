import QtQuick
import "root:/Config"

// An icon that opens onto more of itself.
//
// The four drawer groups in the bar were GTK revealers with a 500-650ms
// transition. Here it is a clipped Item with an animated implicitWidth, which
// the surrounding Row absorbs -- so the neighbouring capsules slide aside on
// their own instead of the bar re-laying itself out.
//
// The close delay is the one thing GTK gave away free: without it, crossing the
// gap between the icon and the revealed content counts as leaving the drawer
// and it snaps shut under the pointer.
Row {
    id: root

    property Component handle
    property Component content
    property int duration: 650
    property bool open: hover.hovered || contentHover.hovered || pinned
    property bool pinned: false

    spacing: 0

    Loader {
        id: handleLoader
        anchors.verticalCenter: parent.verticalCenter
        sourceComponent: root.handle

        HoverHandler {
            id: hover
        }

        TapHandler {
            onTapped: root.pinned = !root.pinned
        }
    }

    Item {
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        implicitHeight: Math.max(inner.implicitHeight, handleLoader.implicitHeight)
        implicitWidth: root.open ? inner.implicitWidth + 6 : 0

        Behavior on implicitWidth {
            NumberAnimation {
                duration: root.duration
                easing.type: Easing.OutQuint
            }
        }

        Loader {
            id: inner
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            sourceComponent: root.content

            HoverHandler {
                id: contentHover
            }
        }
    }
}
