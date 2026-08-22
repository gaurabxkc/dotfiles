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
    readonly property bool hovered: hover.hovered || contentHover.hovered
    property bool pinned: false

    spacing: 0

    property int handleLeftMargin: 8
    property int handleRightMargin: 12
    property bool pinOnTap: true

    signal handleTapped

    Item {
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: handleLoader.implicitWidth + root.handleLeftMargin + root.handleRightMargin
        implicitHeight: handleLoader.implicitHeight

        Loader {
            id: handleLoader
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: root.handleLeftMargin
            sourceComponent: root.handle

            HoverHandler {
                id: hover
            }

            TapHandler {
                onTapped: {
                    if (root.pinOnTap)
                        root.pinned = !root.pinned;
                    root.handleTapped();
                }
            }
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
