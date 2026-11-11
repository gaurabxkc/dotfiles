import QtQuick

// A group drawer: the first module always shows, the rest slide out on hover.
//
// waybar builds this as a GtkRevealer packed BEFORE the handle when
// "transition-left-to-right" is false, which is every drawer on the cockpit
// bar: the hidden modules open to the LEFT of the icon and the bar's right
// edge stays put.
Row {
    id: root

    property bool open: false
    property int duration: 500
    default property alias content: inner.data
    property alias handle: slot.data

    height: parent ? parent.height : 0

    Item {
        clip: true
        height: root.height
        width: root.open ? inner.implicitWidth : 0

        // GtkRevealer eases out cubic over transition-duration.
        Behavior on width {
            NumberAnimation {
                duration: root.duration
                easing.type: Easing.OutCubic
            }
        }

        Row {
            id: inner
            height: root.height
        }
    }

    Row {
        id: slot
        height: root.height
    }
}
