import QtQuick
import "root:/Config"
import "root:/Notifications"

// A buttons-grid button: 74 x 53 (min-height 44 + padding 5), bg-tile,
// radius 12, an 18px glyph; the accent fill when a toggle is on.
Rectangle {
    id: root

    property string glyph: ""
    property bool active: false
    signal clicked

    width: 74
    height: 53.3
    radius: Look.radiusTile
    color: active ? (hover.hovered ? Look.accentHover : Look.accent) : (hover.hovered ? Look.bgTileHover : Look.bgTile)

    Behavior on color {
        ColorAnimation {
            duration: Look.fast
        }
    }

    Text {
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: -1.5
        text: root.glyph
        font.family: Fonts.symbols
        font.pixelSize: 18
        color: root.active ? Look.textOnAccent : hover.hovered ? Look.textPrimary : Look.textSecondary
    }

    HoverHandler {
        id: hover
    }

    TapHandler {
        onTapped: root.clicked()
    }
}
