import QtQuick
import "root:/Config"
import "root:/Widgets"

// One row on the Wi-Fi or Bluetooth page: a glyph, a name, a line under it,
// and a hint on the right. Raised with the accent bar when it is the active
// connection; hover lifts it.
Item {
    id: root

    property string glyph: ""
    property string title: ""
    property string detail: ""
    property string hint: ""
    property bool active: false
    property bool dim: false
    default property alias extra: more.data
    signal clicked

    width: parent ? parent.width : 0
    height: 46 + more.implicitHeight

    // The connected network or device takes the menu fill, like the
    // selected row in menus. Only the row itself: the password field or
    // buttons that open under it stay on the panel's own surface.
    Rectangle {
        width: parent.width
        height: 46
        radius: Style.rSmall
        color: root.active ? Style.menuFill : hover.hovered ? Style.s1 : "transparent"

        Rectangle {
            visible: false
            x: 4
            y: 12
            width: Style.selectBarWidth
            height: 22
            radius: width / 2
            color: Style.selectBar
        }
    }

    Text {
        x: 14
        y: 23 - height / 2
        width: 20
        horizontalAlignment: Text.AlignHCenter
        text: root.glyph
        font.family: Style.symbols
        font.pixelSize: 16
        color: root.active ? Style.menuInk : root.dim ? Style.inkDim : Style.ink
        renderType: Text.QtRendering
    }

    Column {
        x: 44
        y: root.detail ? 7 : 14
        width: parent.width - 44 - (hintText.visible ? hintText.implicitWidth + 24 : 12)
        spacing: 1

        Txt {
            text: root.title
            px: Style.body
            weight: root.active ? Style.strong : Style.regular
            color: root.active ? Style.menuInk : root.dim ? Style.inkSoft : Style.ink
            wrapWidth: parent.width
            maxLines: 1
        }

        Txt {
            visible: root.detail !== ""
            text: root.detail
            px: Style.small
            color: root.active ? Style.a(Style.menuInk, 0.7) : Style.inkDim
            wrapWidth: parent.width
            maxLines: 1
        }
    }

    Txt {
        id: hintText
        visible: root.hint !== ""
        anchors.right: parent.right
        anchors.rightMargin: 12
        y: 23 - height / 2
        text: root.hint
        px: Style.small
        color: root.active ? Style.a(Style.menuInk, 0.7) : Style.inkDim
    }

    HoverHandler {
        id: hover
    }

    TapHandler {
        onTapped: root.clicked()
    }

    // Whatever opens under the row: a password field, buttons.
    Column {
        id: more
        x: 44
        y: 44
        width: parent.width - 56
    }
}
