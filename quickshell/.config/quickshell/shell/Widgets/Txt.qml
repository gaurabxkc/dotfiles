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
    property string family: Style.font
    property int weight: Style.regular
    // Rich text is for tooltips, which mix the UI face with icon glyphs.
    property bool rich: false
    // Line pitch in px for multi-line text; 0 leaves it to the font.
    property real linePitch: 0
    // Or a factor on the face's own line height, the way Pango applies a CSS
    // line-height: 1.5 is half as much again, not 1.5 x the font size.
    property real lineFactor: 1
    // Size in px, for text sized by a GTK stylesheet; overrides pt.
    property real px: 0
    // The face's own style name, when the weight-to-name guess is wrong for
    // it (Segoe UI calls 600 "Semibold", Geist "SemiBold").
    property string styleName: ""
    // Wrapping: give a width and the text wraps to it.
    property real wrapWidth: 0
    property int maxLines: 0
    // Space above and below, for text that stands alone in a Column.
    property real topPadding: 0
    property real bottomPadding: 0

    readonly property int k: 3
    // Segoe names its weights differently from Geist and has no Medium.
    readonly property bool segoe: family.indexOf("Segoe") !== -1
    readonly property real ascent: fm.ascent / k
    readonly property real descent: fm.descent / k

    implicitWidth: (wrapWidth > 0 ? Math.min(inner.implicitWidth, wrapWidth * k) : inner.implicitWidth) / k
    implicitHeight: (wrapWidth > 0 ? inner.height : inner.implicitHeight) / k + topPadding + bottomPadding
    baselineOffset: topPadding + inner.baselineOffset / k

    Text {
        id: inner

        text: root.text
        color: root.color
        textFormat: root.rich ? Text.RichText : Text.PlainText
        renderType: Text.QtRendering
        font.family: root.family
        font.pixelSize: Math.round((root.px > 0 ? root.px : root.pt * 4 / 3) * root.k)
        font.weight: root.weight
        font.styleName: root.styleName !== "" ? root.styleName : root.weight === 500 ? (segoe ? "Regular" : "Medium") : root.weight === 600 ? (segoe ? "Semibold" : "SemiBold") : root.weight >= 700 ? "Bold" : "Regular"
        lineHeightMode: root.linePitch > 0 ? Text.FixedHeight : Text.ProportionalHeight
        lineHeight: root.linePitch > 0 ? root.linePitch * root.k : root.lineFactor
        width: root.wrapWidth > 0 ? root.wrapWidth * root.k : undefined
        wrapMode: root.wrapWidth > 0 ? Text.Wrap : Text.NoWrap
        maximumLineCount: root.maxLines > 0 ? root.maxLines : 1000000
        elide: root.maxLines > 0 ? Text.ElideRight : Text.ElideNone
        y: root.topPadding
        transformOrigin: Item.TopLeft
        scale: 1 / root.k
    }

    FontMetrics {
        id: fm
        font: inner.font
    }
}
