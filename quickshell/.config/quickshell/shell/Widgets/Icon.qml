import QtQuick
import "root:/Config"

// A single glyph from the Nerd Font symbol face.
//
// Named explicitly rather than left to fontconfig fallback: these modules are
// nothing but icons, and letting the UI face claim them first would render the
// handful it happens to cover at the wrong weight beside the ones it does not.
Text {
    property real scale: 1.0

    color: Theme.secondaryFixedDim
    font.family: Fonts.symbols
    font.pointSize: Fonts.size * scale + 2
    verticalAlignment: Text.AlignVCenter
}
