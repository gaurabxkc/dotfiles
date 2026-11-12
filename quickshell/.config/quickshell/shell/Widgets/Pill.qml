import QtQuick
import QtQuick.Effects
import "root:/Config"

// One capsule on the bar, as GTK laid it out.
//
// The item is the module's whole ALLOCATION: full bar height, and wide enough
// to include the CSS margin on both sides. The painted pill is inset by that
// margin. Getting this the other way round -- a pill-sized item with the
// margins faked as Row spacing -- is what the first port did, and it cannot
// express a module whose margin differs from its neighbours' (custom/doctor is
// 4px 5px, the touch dock is 0).
//
// Hover and clicks land on the allocation, margins included, because that is
// where waybar's event box was.
Item {
    id: root

    default property alias content: row.data

    property bool shown: true
    property int marginH: Sizing.marginH
    property int marginV: Sizing.marginV
    property real radius: Style.rMedium
    property int padL: Sizing.paddingH
    property int padR: Sizing.paddingH
    // Only matters to a child that fills the pill, like a workspace button.
    property int padV: 0
    property bool painted: true
    property bool hoverable: true
    property color fill: Style.s1
    property color hoverFill: Style.s2

    readonly property bool hovered: hover.hovered
    // Where the pointer is, in window coordinates. GTK hangs a tooltip off the
    // pointer rather than off the widget, so Tip needs this.
    readonly property real pointerX: hover.point.scenePosition.x
    readonly property real pointerY: hover.point.scenePosition.y

    // On the allocation rather than in the content row: a handler declared
    // inside a Pill lands in that row and stops short of the padding.
    signal clicked(int button)
    signal scrolled(int delta)
    readonly property alias pillHeight: bg.height

    visible: shown
    implicitWidth: row.implicitWidth + padL + padR + marginH * 2
    implicitHeight: Sizing.height

    // Style's one shadow, under every chip.
    RectangularShadow {
        anchors.fill: bg
        visible: root.painted
        radius: bg.radius
        offset.y: 1.5
        blur: 6
        color: Qt.rgba(0, 0, 0, 0.35)
    }

    Rectangle {
        id: bg

        x: root.marginH
        y: root.marginV
        width: root.width - root.marginH * 2
        height: root.height - root.marginV * 2
        radius: Math.min(root.radius, height / 2)
        visible: root.painted
        color: root.hoverable && root.hovered ? root.hoverFill : root.fill
        border.width: Style.outlineWidth
        border.color: Style.outline

        // `transition: background-color 150ms ease`.
        Behavior on color {
            ColorAnimation {
                duration: 150
                easing.type: Easing.InOutQuad
            }
        }
    }

    Row {
        id: row

        x: root.marginH + root.padL
        y: root.marginV + root.padV
        height: bg.height - root.padV * 2
    }

    HoverHandler {
        id: hover
    }

    TapHandler {
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onTapped: (point, button) => root.clicked(button)
    }

    WheelHandler {
        onWheel: event => root.scrolled(event.angleDelta.y)
    }
}
