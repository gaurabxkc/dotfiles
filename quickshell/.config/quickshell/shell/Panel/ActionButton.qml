import QtQuick
import "root:/Config"
import "root:/Widgets"

// A small button in the panel's pages: Connect, Forget, Disconnect.
Rectangle {
    id: root

    property string text: ""
    property bool primary: false
    property bool danger: false
    signal clicked

    width: label.implicitWidth + 24
    height: 28
    radius: Style.rSmall
    color: primary ? (hover.hovered ? Style.a(Style.accent, 0.32) : Style.onFill) : hover.hovered ? Style.s3 : Style.s2
    border.width: Style.outlineWidth
    border.color: Style.outline

    Txt {
        id: label
        anchors.centerIn: parent
        text: root.text
        px: Style.small
        weight: Style.strong
        color: root.danger && hover.hovered ? Style.danger : root.primary ? Style.accent : Style.ink
    }

    HoverHandler {
        id: hover
    }

    TapHandler {
        onTapped: root.clicked()
    }
}
