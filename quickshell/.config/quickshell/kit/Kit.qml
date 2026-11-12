import QtQuick

// One design direction: every number the shell's pieces would share.
QtObject {
    property string name
    property string blurb
    property string font: "Geist"
    property int weight: 500
    property string styleName: "Medium"
    // type scale, px
    property real small: 11.5
    property real body: 13.3
    property real title: 15
    // corner scale
    property real rSmall: 8
    property real rMedium: 14
    property real rLarge: 20
    // surfaces
    property real surfaceAlpha: 1
    property bool outline: false
    property bool shadow: false
    // selection: "fill" (accent fill, dark text), "tint" (accent wash, accent
    // text), "bar" (raised row with an accent bar)
    property string select: "fill"
    // spacing unit
    property real gap: 8
}
