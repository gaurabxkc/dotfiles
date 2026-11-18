import QtQuick
import "root:/Config"
import "root:/Notifications"

// A buttons-grid button: 74 x 53, a tile on the shared surface ladder, an
// 18px glyph; when a toggle is on, Style's accent wash and accent glyph.
Rectangle {
    id: root

    property string glyph: ""
    property bool active: false
    // A word in the corner: the tablet tile's auto / on / off.
    property string badge: ""
    signal clicked

    width: 74
    height: 53.3
    radius: Look.radiusTile
    color: active ? (hover.hovered ? Look.accentHover : Look.accentDim) : (hover.hovered ? Look.bgTileHover : Look.bgTile)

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
        color: root.active ? Look.accent : hover.hovered ? Look.textPrimary : Look.textSecondary
    }

    Text {
        visible: root.badge !== ""
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 5
        text: root.badge
        font.family: Fonts.ui
        font.pixelSize: 10
        font.weight: 600
        color: root.active ? Look.accent : Look.textSecondary
    }

    HoverHandler {
        id: hover
    }

    TapHandler {
        onTapped: root.clicked()
    }
}
