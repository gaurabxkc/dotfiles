import QtQuick
import "root:/Config"

// A square toggle for the control centre grid.
Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property bool on: false

    signal toggled

    implicitWidth: 76
    implicitHeight: 60
    radius: 14
    color: on ? Theme.primary : hover.hovered ? Theme.surfaceContainerHigh : Theme.surfaceContainerHighest

    Behavior on color {
        ColorAnimation {
            duration: 140
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: 2

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.icon
            font.family: Fonts.symbols
            font.pointSize: Fonts.size + 3
            color: root.on ? Theme.onPrimary : Theme.onSurface
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.label
            font.family: Fonts.ui
            font.pointSize: Fonts.sizeSmall - 1
            color: root.on ? Theme.onPrimary : Theme.onSurfaceVariant
        }
    }

    HoverHandler {
        id: hover
    }

    TapHandler {
        onTapped: root.toggled()
    }
}
