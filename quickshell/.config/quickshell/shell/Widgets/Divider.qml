import QtQuick
import "root:/Config"

// The hairline between two sections of one slab.
//
// This is the whole difference between a slab and two capsules touching, so the
// two things that make it read as a rule rather than a seam both matter:
//
//   inset    Shorter than the slab is tall. Run it edge to edge and the eye
//            reads the slab as split in two rather than sectioned.
//   colour   outlineVariant, the same shade the empty workspace and the slider
//            trough use. A background shade disappears on the light palettes;
//            outline is too strong and turns the rule into a border.
Rectangle {
    property int inset: Sizing.dividerInset

    width: 1
    height: Math.max(1, parent ? parent.height - inset * 2 : 0)
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    color: Theme.outlineVariant
}
