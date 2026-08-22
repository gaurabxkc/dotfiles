import QtQuick
import Quickshell
import Quickshell.Wayland
import "root:/Config"
import "root:/Services"
import "root:/Widgets"

// The gallery pickers. Full-screen, dimmed, one large card at a time.
PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    WlrLayershell.namespace: "quickshell:launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: Preview.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    visible: Preview.open

    // A real scrim. The cards are large and bright -- wallpapers especially --
    // and without it they compete with whatever is behind them.
    Rectangle {
        anchors.fill: parent
        color: Theme.scrim
        opacity: 0.55

        MouseArea {
            anchors.fill: parent
            onClicked: Preview.close()
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: 22
        width: parent.width

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Preview.title
            color: Theme.onSurface
            font.family: Fonts.ui
            font.pointSize: Fonts.size + 8
            font.weight: 300
        }

        Carousel {
            id: carousel

            width: parent.width
            cardWidth: 460
            cardHeight: 280
            model: Preview.items
            focus: Preview.open
            card: Preview.mode === "theme" ? themeCard : wallCard

            onAccepted: i => Preview.accept(i)
            onCancelled: Preview.close()

            // The controller owns which item starts selected -- the active
            // palette, or the wallpaper already set -- so the gallery opens
            // where you are rather than at the front.
            Component.onCompleted: currentIndex = Preview.index
        }

        // Name of the centre card, under it, as the carousel has always shown.
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: {
                const item = Preview.items[carousel.currentIndex];
                return item ? item.label : "";
            }
            color: Theme.onSurface
            font.family: Fonts.ui
            font.pointSize: Fonts.size + 3
            font.weight: 500
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: (carousel.currentIndex + 1) + " of " + Preview.items.length + "     ← →  move     ↵  apply     esc  cancel"
            color: Theme.outlineVariant
            font.family: Fonts.ui
            font.pointSize: Fonts.sizeSmall
        }
    }

    Component {
        id: themeCard
        ThemeCard {}
    }

    Component {
        id: wallCard
        WallCard {}
    }

    // Reopening should land on the active item again, not wherever the last
    // visit left the view.
    Connections {
        target: Preview

        function onOpenChanged() {
            if (Preview.open)
                carousel.currentIndex = Preview.index;
        }
    }
}
