import QtQuick
import "root:/Config"

// Text at the size and weight waybar drew it.
//
// Two things Qt gets wrong if simply asked, both found by measuring: the same
// string came out 3 to 8 percent narrower here than on waybar.
//
//   size    Qt rounds a font to WHOLE pixels. 10pt is 13.33px and was drawn at
//           13. So the text is set at three times the size, where every point
//           size this bar uses is a whole number of pixels (9pt = 36, 10pt =
//           40, 11pt = 44), and scaled back down by three.
//
//   weight  `font.weight: 500` on family "Geist" resolved to Geist Regular.
//           The Medium face is only found by style name.
//
// So this is an Item wrapping a Text, and its size, baseline and metrics are
// the scaled-down ones. Use `pt`, not font.pointSize.
Item {
    id: root

    property string text: ""
    property color color: Theme.secondaryFixedDim
    property real pt: Fonts.size
    property string family: Fonts.ui
    property int weight: Fonts.weight
    // Rich text is for tooltips, which mix the UI face with icon glyphs.
    property bool rich: false
    // Line pitch in px for multi-line text; 0 leaves it to the font.
    property real linePitch: 0

    readonly property int k: 3
    readonly property real ascent: fm.ascent / k
    readonly property real descent: fm.descent / k

    implicitWidth: inner.implicitWidth / k
    implicitHeight: inner.implicitHeight / k
    baselineOffset: inner.baselineOffset / k

    Text {
        id: inner

        text: root.text
        color: root.color
        textFormat: root.rich ? Text.RichText : Text.PlainText
        renderType: Text.QtRendering
        font.family: root.family
        font.pixelSize: Math.round(root.pt * 4 / 3 * root.k)
        font.weight: root.weight
        font.styleName: root.weight === 500 ? "Medium" : root.weight === 600 ? "SemiBold" : root.weight >= 700 ? "Bold" : "Regular"
        lineHeightMode: root.linePitch > 0 ? Text.FixedHeight : Text.ProportionalHeight
        lineHeight: root.linePitch > 0 ? root.linePitch * root.k : 1
        transformOrigin: Item.TopLeft
        scale: 1 / root.k
    }

    FontMetrics {
        id: fm
        font: inner.font
    }
}
