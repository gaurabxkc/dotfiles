import QtQuick
import "root:/Config"
import "root:/Services"
import "root:/Widgets"
import "root:/lib/Icons.js" as Icons

// The distro mark, which opens the launcher.
//
// The capsule profiles gave this an eight-app drawer that slid out on hover.
// Here it does not: hover is what opens the SLAB, and a drawer inside a slab
// that is itself opening is two animations fighting over the same pointer. The
// apps have a launcher and a keybind; this is the affordance, not the menu.
Item {
    id: root

    implicitWidth: glyph.implicitWidth
    implicitHeight: glyph.implicitHeight

    Icon {
        id: glyph
        anchors.centerIn: parent
        text: Icons.distro
        color: hover.hovered ? Theme.primary : Theme.secondaryFixedDim
        scale: 1.1

        Behavior on color {
            ColorAnimation {
                duration: 150
            }
        }
    }

    HoverHandler {
        id: hover
    }

    Tip {
        item: root
        active: hover.hovered
        text: "Applications"
    }

    TapHandler {
        onTapped: Launcher.drun()
    }
}
