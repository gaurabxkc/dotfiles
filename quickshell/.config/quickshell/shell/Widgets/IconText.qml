import QtQuick
import "root:/Config"

// "{icon} <span size='10pt'>{value}</span>" -- the label most modules use.
//
// In waybar that is ONE Pango line: three runs at two sizes sharing a
// baseline, and the line box is the tallest ascent over the deepest descent.
// Centring two Text items independently puts the small icon a pixel above the
// larger digits, so the runs are laid out here the way Pango does it.
Item {
    id: root

    property string icon: ""
    property string value: ""
    property color tint: Theme.secondaryFixedDim
    property real iconPt: Fonts.size
    property real valuePt: Fonts.size + 1
    // format-critical on the temperature puts the en space INSIDE the larger
    // span, so the gap scales with the icon. Everywhere else it is body size.
    property real gapPt: Fonts.size

    // Measured, not derived: with the runs laid out on the shared baseline as
    // above, the whole line still sat 1.5px higher than Pango put it, on the
    // clock, the battery and the CPU reading alike.
    readonly property real drop: 1.5

    readonly property real ascent: Math.max(ic.ascent, gap.ascent, val.ascent)
    readonly property real descent: Math.max(ic.descent, gap.descent, val.descent)

    implicitWidth: ic.implicitWidth + gap.implicitWidth + val.implicitWidth
    implicitHeight: Math.ceil(ascent + descent)

    Glyph {
        id: ic
        y: root.ascent - ascent + root.drop
        text: root.icon
        color: root.tint
        pt: root.iconPt
    }

    Txt {
        id: gap
        x: ic.implicitWidth
        y: root.ascent - ascent + root.drop
        text: " "
        pt: root.gapPt
    }

    Txt {
        id: val
        x: ic.implicitWidth + gap.implicitWidth
        y: root.ascent - ascent + root.drop
        text: root.value
        color: root.tint
        pt: root.valuePt
    }
}
