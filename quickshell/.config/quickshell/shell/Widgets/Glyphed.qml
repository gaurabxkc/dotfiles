import QtQuick
import "root:/Config"

// A line of GTK-font text that may start with Nerd Font icons, as osd.sh's
// "<glyph>  70%" summaries do. swaync drew those glyphs from a face that
// lacks them, so they came out as a dot; here they take the symbol face.
Row {
    id: root

    property string text: ""
    property real px: 16
    property int weight: 400
    property string styleName: ""
    property color color: "white"

    readonly property var parts: {
        const m = String(text).match(/^((?:[-]|[\uDB80-\uDBFF][\uDC00-\uDFFF])+)(\s*)([\s\S]*)$/);
        return m ? [m[1], m[2], m[3]] : ["", "", String(text)];
    }


    Txt {
        visible: root.parts[0] !== ""
        anchors.baseline: body.baseline
        text: root.parts[0] + root.parts[1]
        family: Fonts.symbols
        px: root.px
        weight: 400
        color: root.color
    }

    Txt {
        id: body
        text: root.parts[2]
        family: Fonts.gtk
        px: root.px
        weight: root.weight
        styleName: root.styleName
        color: root.color
        wrapWidth: root.width > 0 ? Math.max(1, root.width - x) : 0
        maxLines: 2
    }
}
